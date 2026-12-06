#!/bin/bash

# Script for working with the GitLab API via CLI
# Used by the GitLab Workflow Manager agent

GITLAB_TOKEN_FILE="{{GITLAB_TOKEN_PATH}}"
PROJECT_SLUG="${1:-$(basename -s .git "$(git remote get-url origin 2>/dev/null)")}"
PROJECT_ID="{{GITLAB_GROUP}}%2F${PROJECT_SLUG}"


# Function to get the dev pipeline status
get_dev_pipeline_status() {
    if [ ! -f "$GITLAB_TOKEN_FILE" ]; then
        echo "ERROR: GitLab token file not found at $GITLAB_TOKEN_FILE"
        return 1
    fi
    
    local token=$(cat "$GITLAB_TOKEN_FILE")
    
    # Get the status of the last dev pipeline
    curl -s --header "PRIVATE-TOKEN: $token" \
        "https://{{GITLAB_HOST}}/api/v4/projects/$PROJECT_ID/pipelines?ref=dev&per_page=1" | \
        jq -r '.[0].status'
}

# Function to create a GitLab Issue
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
        "https://{{GITLAB_HOST}}/api/v4/projects/$PROJECT_ID/issues" | jq -c '{id, iid, web_url}'
}

# Function to check an existing Issue  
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

# Function to get the MR status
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

# Function to create an MR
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
        "https://{{GITLAB_HOST}}/api/v4/projects/$PROJECT_ID/merge_requests" | jq -c '{id, iid, state, web_url}'
}

# Check the availability of the environment URL
check_environment_url() {
    local url="$1"
    
    if [ -z "$url" ]; then
        echo "ERROR: URL is empty"
        return 1
    fi
    
    curl -s -o /dev/null -w '%{http_code}' "$url"
}

# Output the pipeline status
echo "GitLab Workflow Manager - Status Check"
echo "---------------------------------------"

echo "Checking dev pipeline status..."
PIPELINE_STATUS=$(get_dev_pipeline_status)
echo "Pipeline status: $PIPELINE_STATUS"

echo "All checks completed successfully"
