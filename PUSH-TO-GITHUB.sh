#!/bin/bash
# Script to push portfolio to GitHub
# Run this after creating your GitHub repository

set -e  # Exit on error

echo "🚀 Fiverr Portfolio - GitHub Push Script"
echo "========================================"
echo ""

# Check if we're in the right directory
if [ ! -f "README.md" ] || [ ! -d ".git" ]; then
    echo "❌ Error: Must run from fiverr-portfolio directory"
    exit 1
fi

echo "📋 Current Git Status:"
git status
echo ""

# Prompt for GitHub username
read -p "Enter your GitHub username: " GITHUB_USER

if [ -z "$GITHUB_USER" ]; then
    echo "❌ Error: Username cannot be empty"
    exit 1
fi

# Repository name
REPO_NAME="fiverr-portfolio"
REPO_URL="https://github.com/${GITHUB_USER}/${REPO_NAME}.git"

echo ""
echo "📦 Repository URL: ${REPO_URL}"
echo ""

# Check if remote already exists
if git remote | grep -q "^origin$"; then
    echo "⚠️  Remote 'origin' already exists"
    read -p "Remove and re-add? (y/n): " REMOVE_REMOTE
    if [ "$REMOVE_REMOTE" = "y" ]; then
        git remote remove origin
        echo "✓ Removed existing remote"
    else
        echo "Keeping existing remote"
    fi
fi

# Add remote if it doesn't exist
if ! git remote | grep -q "^origin$"; then
    echo "🔗 Adding remote: origin"
    git remote add origin "$REPO_URL"
    echo "✓ Remote added"
fi

echo ""
echo "📤 Ready to push to GitHub"
echo ""
echo "⚠️  Make sure you have created the repository on GitHub first!"
echo "   Visit: https://github.com/new"
echo "   Name: $REPO_NAME"
echo "   Type: Public"
echo ""

read -p "Have you created the GitHub repository? (y/n): " REPO_CREATED

if [ "$REPO_CREATED" != "y" ]; then
    echo ""
    echo "Please create the repository first, then run this script again."
    echo ""
    echo "Quick steps:"
    echo "1. Go to https://github.com/new"
    echo "2. Repository name: $REPO_NAME"
    echo "3. Description: Professional OpenClaw AgentSkills Portfolio"
    echo "4. Make it Public"
    echo "5. Do NOT initialize with README (we already have one)"
    echo "6. Click 'Create repository'"
    echo ""
    exit 0
fi

echo ""
echo "🚀 Pushing to GitHub..."
echo ""

# Push to GitHub
if git push -u origin master; then
    echo ""
    echo "✅ Successfully pushed to GitHub!"
    echo ""
    echo "🎉 Your portfolio is now live at:"
    echo "   https://github.com/${GITHUB_USER}/${REPO_NAME}"
    echo ""
    echo "📋 Next steps:"
    echo "1. Update README.md with your actual contact info"
    echo "2. Create visual assets (see SCREENSHOTS.md)"
    echo "3. Set up Fiverr gig"
    echo "4. Share your portfolio!"
    echo ""
else
    echo ""
    echo "❌ Push failed. Common issues:"
    echo "1. Repository doesn't exist on GitHub - create it first"
    echo "2. Authentication failed - check your Git credentials"
    echo "3. Branch name mismatch - try 'git push -u origin main' instead"
    echo ""
    echo "For help, visit: https://docs.github.com/en/get-started"
fi

echo ""
echo "📊 Repository Statistics:"
echo "Commits: $(git log --oneline | wc -l)"
echo "Files: $(git ls-files | wc -l)"
echo "Size: $(du -sh .git | cut -f1)"
echo ""
