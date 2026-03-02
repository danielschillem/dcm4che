#!/bin/sh
# -------------------------------------------------------------------------
# install.sh - DCM4CHE Installer for Unix/Linux/macOS
# -------------------------------------------------------------------------
# Sets up DCM4CHE_HOME and optionally adds the bin directory to PATH
# in the current user's shell profile.
#
# Usage: ./bin/install.sh [--prefix <dir>] [--no-profile]
#   --prefix <dir>    Install to <dir> instead of the current distribution
#                     directory (performs a copy)
#   --no-profile      Skip updating the shell profile file
# -------------------------------------------------------------------------

DIRNAME="`dirname "$0"`"
DCM4CHE_DIST=`cd "$DIRNAME"/..; pwd`

PREFIX=""
UPDATE_PROFILE=true

while [ "$#" -gt 0 ]; do
    case "$1" in
        --prefix)
            shift
            PREFIX="$1"
            ;;
        --no-profile)
            UPDATE_PROFILE=false
            ;;
        *)
            echo "Unknown option: $1"
            echo "Usage: $0 [--prefix <dir>] [--no-profile]"
            exit 1
            ;;
    esac
    shift
done

# -------------------------------------------------------------------------
# Check Java requirement (Java 17+)
# -------------------------------------------------------------------------
if [ "x$JAVA_HOME" != "x" ]; then
    JAVA="$JAVA_HOME/bin/java"
else
    JAVA="java"
fi

if ! command -v "$JAVA" > /dev/null 2>&1; then
    echo "ERROR: Java not found. Please install Java 17 or newer and set JAVA_HOME."
    exit 1
fi

JAVA_VERSION=`"$JAVA" -version 2>&1 | head -1 | sed 's/.*version "\([0-9]*\).*/\1/'`

if [ -z "$JAVA_VERSION" ] || [ "$JAVA_VERSION" -lt 17 ] 2>/dev/null; then
    JAVA_FULL_VERSION=`"$JAVA" -version 2>&1 | head -1`
    echo "ERROR: Java 17 or newer is required. Found: $JAVA_FULL_VERSION"
    exit 1
fi

echo "Java $JAVA_VERSION detected."

# -------------------------------------------------------------------------
# Determine installation directory
# -------------------------------------------------------------------------
if [ -n "$PREFIX" ]; then
    DCM4CHE_HOME="$PREFIX"
    if [ "$DCM4CHE_HOME" != "$DCM4CHE_DIST" ]; then
        echo "Copying distribution to $DCM4CHE_HOME ..."
        mkdir -p "$DCM4CHE_HOME"
        cp -R "$DCM4CHE_DIST/." "$DCM4CHE_HOME/"
        if [ $? -ne 0 ]; then
            echo "ERROR: Failed to copy distribution to $DCM4CHE_HOME"
            exit 1
        fi
    fi
else
    DCM4CHE_HOME="$DCM4CHE_DIST"
fi

echo "DCM4CHE_HOME set to $DCM4CHE_HOME"

# Ensure bin scripts are executable
chmod -R 755 "$DCM4CHE_HOME/bin"

# -------------------------------------------------------------------------
# Update shell profile
# -------------------------------------------------------------------------
if $UPDATE_PROFILE; then
    # Determine which profile file to update
    PROFILE=""
    if [ -f "$HOME/.bash_profile" ]; then
        PROFILE="$HOME/.bash_profile"
    elif [ -f "$HOME/.bashrc" ]; then
        PROFILE="$HOME/.bashrc"
    elif [ -f "$HOME/.profile" ]; then
        PROFILE="$HOME/.profile"
    elif [ -f "$HOME/.zshrc" ]; then
        PROFILE="$HOME/.zshrc"
    fi

    if [ -z "$PROFILE" ]; then
        PROFILE="$HOME/.profile"
    fi

    # Check if DCM4CHE_HOME is already set in the profile
    if grep -q "DCM4CHE_HOME" "$PROFILE" 2>/dev/null; then
        echo "WARNING: DCM4CHE_HOME already defined in $PROFILE. Skipping profile update."
        echo "  To update manually, set:"
        echo "    export DCM4CHE_HOME=\"$DCM4CHE_HOME\""
        echo "    export PATH=\"\$PATH:\$DCM4CHE_HOME/bin\""
    else
        echo "" >> "$PROFILE"
        echo "# DCM4CHE DICOM Toolkit" >> "$PROFILE"
        echo "export DCM4CHE_HOME=\"$DCM4CHE_HOME\"" >> "$PROFILE"
        echo "export PATH=\"\$PATH:\$DCM4CHE_HOME/bin\"" >> "$PROFILE"
        echo "Shell profile updated: $PROFILE"
        echo "  Please run 'source $PROFILE' or start a new shell to apply the changes."
    fi
else
    echo "Skipping profile update (--no-profile specified)."
    echo "  To configure manually, add to your shell profile:"
    echo "    export DCM4CHE_HOME=\"$DCM4CHE_HOME\""
    echo "    export PATH=\"\$PATH:\$DCM4CHE_HOME/bin\""
fi

echo ""
echo "DCM4CHE ${project.version} installation complete."
echo "  Home directory : $DCM4CHE_HOME"
echo "  Bin directory  : $DCM4CHE_HOME/bin"
echo ""
echo "Run 'dcmdump --help' to verify the installation."
