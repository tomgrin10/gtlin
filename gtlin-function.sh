#!/bin/bash

# Function to create a git branch from a Linear issue
# Usage: gtlin "ABC-123-fix-user-authentication"
#
# Optional: set GTLIN_ISSUE_PREFIX to your Linear team key (e.g. ABC) to only
# accept branches for that team. When unset, any Linear issue key is accepted.
gtlin() {
    local branch_name="$1"
    
    # Validate input
    if [[ -z "$branch_name" ]]; then
        echo "Error: Branch name is required"
        echo "Usage: gtlin '${GTLIN_ISSUE_PREFIX:-ABC}-123-name-of-branch'"
        return 1
    fi
    
    # Check if LINEAR_API_KEY is set
    if [[ -z "$LINEAR_API_KEY" ]]; then
        echo "Error: LINEAR_API_KEY environment variable is not set"
        echo "Please set your Linear API token: export LINEAR_API_KEY='your-token-here'"
        return 1
    fi
    
    # Build the issue key pattern: the configured team key, or any Linear key
    local prefix="${GTLIN_ISSUE_PREFIX:-}"
    local key_pattern
    if [[ -n "$prefix" ]]; then
        if [[ ! "$prefix" =~ ^[A-Za-z0-9]+$ ]]; then
            echo "Error: GTLIN_ISSUE_PREFIX must contain only letters and digits (e.g., ABC)"
            return 1
        fi
        key_pattern="^${prefix}-[0-9]+"
    else
        key_pattern="^[A-Z][A-Z0-9]*-[0-9]+"
    fi
    
    # Extract Linear issue ID from branch name (e.g., ABC-123 from ABC-123-fix-user-auth)
    local issue_id
    issue_id=$(echo "$branch_name" | grep -oE "$key_pattern")
    
    if [[ -z "$issue_id" ]]; then
        echo "Error: Branch name must start with a Linear issue key (e.g., ${prefix:-ABC}-123-branch-name)"
        return 1
    fi
    
    echo "Extracting issue ID: $issue_id"
    
    # Get issue title using Linear CLI
    local issue_title
    issue_title=$(linear issue title "$issue_id" 2>/dev/null)
    
    # Check if Linear CLI command was successful
    if [[ $? -ne 0 || -z "$issue_title" ]]; then
        echo "Error: Failed to get issue title for $issue_id"
        echo "Make sure the issue exists and you have access to it"
        return 1
    fi
    
    echo "Found Linear issue: $issue_title"
    
    # Run gt create command with the issue title
    echo "Creating branch with gt..."
    gt create "$branch_name" -m "$issue_title"
    
    if [[ $? -ne 0 ]]; then
        echo "Error: gt create command failed"
        return 1
    fi
    
    # Push the branch and open a PR. Uses the built-in `gt submit` command
    # rather than a user-defined alias, so it works on any Graphite setup.
    echo "Submitting branch with gt submit..."
    gt submit --no-edit
    
    if [[ $? -ne 0 ]]; then
        echo "Warning: gt submit command failed"
        return 1
    fi
    
    echo "✅ Successfully created branch '$branch_name' with Linear issue title: '$issue_title'"
}

# Export the function so it's available in the shell
export -f gtlin
