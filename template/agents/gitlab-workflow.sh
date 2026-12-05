#!/bin/bash

# Скрипт для работы с GitLab API через CLI
# Используется GitLab Workflow Manager агентом

GITLAB_TOKEN_FILE="{{GITLAB_TOKEN_PATH}}"
PROJECT_SLUG="${1:-$(basename -s .git "$(git remote get-url origin 2>/dev/null)")}"
PROJECT_ID="{{GITLAB_GROUP}}%2F${PROJECT_SLUG}"


# Функция для получения статуса pipeline ветки dev
get_dev_pipeline_status() {
    if [ ! -f "$GITLAB_TOKEN_FILE" ]; then
        echo "ERROR: GitLab token file not found at $GITLAB_TOKEN_FILE"
        return 1
    fi
    
    local token=$(cat "$GITLAB_TOKEN_FILE")
    
    # Получаем статус последнего pipeline для ветки dev
    curl -s --header "PRIVATE-TOKEN: $token" \
        "https://{{GITLAB_HOST}}/api/v4/projects/$PROJECT_ID/pipelines?ref=dev&per_page=1" | \
        jq -r '.[0].status'
}

# Функция для создания GitLab Issue
create_gitlab_issue() {
    local title="$1"
    local description="$2"
    
    if [ ! -f "$GITLAB_TOKEN_FILE" ]; then
        echo "ERROR: GitLab token file not found at $GITLAB_TOKEN_FILE"
        return 1
    fi
    
    local token=$(cat "$GITLAB_TOKEN_FILE")
    
    curl -s --header "PRIVATE-TOKEN: $token" \
        --header "Content-Type: application/json" \
        --request POST \
        --data "{\"title\":\"$title\",\"description\":\"$description\"}" \
        "https://{{GITLAB_HOST}}/api/v4/projects/$PROJECT_ID/issues"
}

# Функция для проверки существующего Issue  
check_issue_exists() {
    local issue_title="$1"
    
    if [ ! -f "$GITLAB_TOKEN_FILE" ]; then
        echo "ERROR: GitLab token file not found at $GITLAB_TOKEN_FILE"
        return 1
    fi
    
    local token=$(cat "$GITLAB_TOKEN_FILE")
    
    curl -s --header "PRIVATE-TOKEN: $token" \
        "https://{{GITLAB_HOST}}/api/v4/projects/$PROJECT_ID/issues?search=$issue_title" | \
        jq -r '.[0].iid'
}

# Функция для получения статуса MR
get_merge_request_status() {
    local source_branch="$1"
    
    if [ ! -f "$GITLAB_TOKEN_FILE" ]; then
        echo "ERROR: GitLab token file not found at $GITLAB_TOKEN_FILE"
        return 1
    fi
    
    local token=$(cat "$GITLAB_TOKEN_FILE")
    
    curl -s --header "PRIVATE-TOKEN: $token" \
        "https://{{GITLAB_HOST}}/api/v4/projects/$PROJECT_ID/merge_requests?source_branch=$source_branch&state=opened" | \
        jq -r '.[0].state'
}

# Функция для создания MR
create_merge_request() {
    local source_branch="$1"
    local target_branch="$2"
    local title="$3"
    
    if [ ! -f "$GITLAB_TOKEN_FILE" ]; then
        echo "ERROR: GitLab token file not found at $GITLAB_TOKEN_FILE"
        return 1
    fi
    
    local token=$(cat "$GITLAB_TOKEN_FILE")
    
    curl -s --header "PRIVATE-TOKEN: $token" \
        --header "Content-Type: application/json" \
        --request POST \
        --data "{\"source_branch\":\"$source_branch\",\"target_branch\":\"$target_branch\",\"title\":\"$title\"}" \
        "https://{{GITLAB_HOST}}/api/v4/projects/$PROJECT_ID/merge_requests"
}

# Проверка доступности URL окружения
check_environment_url() {
    local url="$1"
    
    if [ -z "$url" ]; then
        echo "ERROR: URL is empty"
        return 1
    fi
    
    curl -s -o /dev/null -w '%{http_code}' "$url"
}

# Вывод статуса pipeline
echo "GitLab Workflow Manager - Status Check"
echo "---------------------------------------"

echo "Checking dev pipeline status..."
PIPELINE_STATUS=$(get_dev_pipeline_status)
echo "Pipeline status: $PIPELINE_STATUS"

echo "All checks completed successfully"
