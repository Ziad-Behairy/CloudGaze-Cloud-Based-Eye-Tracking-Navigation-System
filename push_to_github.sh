#!/bin/bash

# CloudGaze - Push to GitHub Script

echo "========================================"
echo "CloudGaze - Push to GitHub"
echo "========================================"
echo ""

# Check if we're in the right directory
if [ ! -f "README.md" ]; then
    echo "❌ Error: Not in CloudGaze directory!"
    echo "Run this from: ~/CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System/"
    exit 1
fi

echo "📊 Checking unpushed commits..."
UNPUSHED=$(git log origin/main..main --oneline | wc -l)
echo "Found $UNPUSHED unpushed commit(s)"
echo ""

if [ $UNPUSHED -eq 0 ]; then
    echo "✅ All commits already pushed!"
    exit 0
fi

echo "Commits to push:"
git log origin/main..main --oneline
echo ""

# Try pushing to main
echo "🚀 Attempting to push to main branch..."
if git push origin main 2>/dev/null; then
    echo "✅ Successfully pushed to main!"
    exit 0
else
    echo "⚠️  Direct push to main failed (likely branch protection)"
    echo ""
    echo "Creating Pull Request instead..."
    echo ""

    # Create a new branch
    BRANCH_NAME="add-improvements-$(date +%Y%m%d-%H%M%S)"
    git checkout -b "$BRANCH_NAME"

    # Push to new branch
    if git push -u origin "$BRANCH_NAME"; then
        echo ""
        echo "✅ Successfully pushed to branch: $BRANCH_NAME"
        echo ""
        echo "📝 Next steps:"
        echo "1. Go to: https://github.com/Ziad-Behairy/CloudGaze-Cloud-Based-Eye-Tracking-Navigation-System"
        echo "2. Click the 'Compare & pull request' button"
        echo "3. Review and merge the PR"
        echo ""
        echo "Your 5 commits will then be on the main branch!"
    else
        echo ""
        echo "❌ Push failed. Please try manually:"
        echo ""
        echo "git push origin main"
        echo ""
        echo "Or contact your repository administrator for push permissions."
    fi
fi
