# Add an existing project folder to projects.config.zsh so nav/run can find it.
# The alias is derived from the folder name. If the folder or alias is already
# registered, asks whether to update it; without a run command, the existing one
# is kept.
#
# Usage:
#   add-project <path> [run-command]
#
# Examples:
#   add-project .
#   add-project ~/docs/projects/personal/my-app "npm run dev"

function add-project() {
  local project_path="${1:-}"
  local project_commands="${*:2}"
  local project_alias
  local existing_alias
  local existing_path
  local existing_commands
  local key
  local reply

  if [[ -z "$project_path" ]]; then
    echo "${RED}Error:${NC} Usage: add-project <path> [run-command]"
    return 1
  fi

  project_path="${project_path/#\~/$HOME}"
  project_path="${project_path:a}"

  if [[ ! -d "$project_path" ]]; then
    echo "${RED}Error:${NC} Project folder not found: $project_path"
    return 1
  fi

  project_alias="$(get_project_alias "${project_path:t}")"

  if [[ -z "$project_alias" ]]; then
    echo "${RED}Error:${NC} Could not determine an alias from: $project_path"
    return 1
  fi
  if [[ "$project_commands" == *$'\n'* ]]; then
    echo "${RED}Error:${NC} Run command must be a single line."
    return 1
  fi
  if [[ ! -f "$_CZSH_PROJECTS_CONFIG" ]]; then
    echo "${RED}Error:${NC} projects.config.zsh not found: $_CZSH_PROJECTS_CONFIG"
    return 1
  fi

  # Reload so projects added from other terminals are seen
  PROJECTS=()
  source "$_CZSH_PROJECTS_CONFIG"

  # An entry for this folder wins over one that only shares the alias
  [[ -n "${PROJECTS[$project_alias]}" ]] && existing_alias="$project_alias"
  for key in "$project_alias" ${(ok)PROJECTS}; do
    existing_path="$(get_project_path "$key")"
    existing_path="${existing_path/#\~/$HOME}"
    if [[ -n "$existing_path" && "${existing_path:A}" == "${project_path:A}" ]]; then
      existing_alias="$key"
      break
    fi
  done

  if [[ -n "$existing_alias" ]]; then
    existing_path="$(get_project_path "$existing_alias")"
    existing_path="${existing_path/#\~/$HOME}"
    existing_commands="$(get_project_commands "$existing_alias")"
    project_commands="${project_commands:-$existing_commands}"

    echo "${YELLOW}Project '${existing_alias}' already exists:${NC}"
    print -r -- "  Path:        $existing_path"
    print -r -- "  Run command: $existing_commands"

    if [[ "${existing_path:A}" == "${project_path:A}" && "$project_commands" == "$existing_commands" ]]; then
      echo "Nothing to update."
      return 0
    fi

    echo "${BLUE}Update it to:${NC}"
    print -r -- "  Path:        $project_path"
    print -r -- "  Run command: $project_commands"
    echo -n "Update? [y/N] "
    read -r reply
    if [[ "${reply:l}" != (y|yes) ]]; then
      echo "Cancelled, nothing changed."
      return 1
    fi

    update_project "$existing_alias" "$project_path" "$project_commands"
    return
  fi

  register_project "$project_alias" "$project_path" "${project_commands:-$_CZSH_DEFAULT_RUN_COMMAND}"
}
compdef _directories add-project
