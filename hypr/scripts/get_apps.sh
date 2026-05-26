#!/usr/bin/env bash
# Outputs: name|exec|iconpath|desktop_id per line, sorted case-insensitively.
# iconpath is a resolved absolute file path (or empty if not found).

resolve_icon() {
    local name="$1"
    [ -z "$name" ] && return
    # Already absolute
    if [[ "$name" == /* ]] && [ -f "$name" ]; then echo "$name"; return; fi
    
    # Priority dirs: prefer 48px png, then scalable svg, then larger sizes, then pixmaps
    local dirs=(
        "$HOME/.local/share/icons/hicolor/48x48/apps"
        "$HOME/.local/share/icons/hicolor/scalable/apps"
        "/usr/share/icons/hicolor/48x48/apps"
        "/usr/share/icons/hicolor/scalable/apps"
        "/usr/share/icons/hicolor/256x256/apps"
        "/usr/share/icons/hicolor/128x128/apps"
        "/usr/share/icons/hicolor/64x64/apps"
        "/usr/share/pixmaps"
        "$HOME/.local/share/icons"
        "/var/lib/flatpak/exports/share/icons/hicolor/scalable/apps"
        "/var/lib/flatpak/exports/share/icons/hicolor/128x128/apps"
        "/var/lib/flatpak/exports/share/icons/hicolor/64x64/apps"
        "$HOME/.local/share/flatpak/exports/share/icons/hicolor/scalable/apps"
        "/var/lib/snapd/desktop/icons" # Snap icons
    )
    for d in "${dirs[@]}"; do
        [ -f "$d/$name.png" ] && echo "$d/$name.png" && return
        [ -f "$d/$name.svg" ] && echo "$d/$name.svg" && return
        [ -f "$d/$name.xpm" ] && echo "$d/$name.xpm" && return
    done
}

parse_desktop() {
    local f="$1"
    local name="" exec_="" icon="" nodisplay="" type="" categories="" in_entry=0

    # Removed IFS= so `read` trims leading/trailing whitespace automatically.
    # Added `|| [[ -n "$line" ]]` to catch lines missing a trailing newline.
    while read -r line || [[ -n "$line" ]]; do
        # Strip carriage returns (DOS line endings)
        line="${line%$'\r'}"

        # Skip empty lines and comments
        [[ -z "$line" || "$line" == \#* ]] && continue

        if [[ "$line" == "[Desktop Entry]" ]]; then
            in_entry=1
            continue
        elif [[ "$line" == [*] ]]; then
            # We hit another section header (e.g. [Desktop Action]), stop parsing
            [ $in_entry -eq 1 ] && break
        fi

        [ $in_entry -eq 0 ] && continue

        # Extract values
        if [[ "$line" == Type=* ]]; then
            type="${line#Type=}"
        elif [[ "$line" == Name=* && -z "$name" ]]; then
            name="${line#Name=}"
        elif [[ "$line" == Exec=* && -z "$exec_" ]]; then
            exec_="${line#Exec=}"
        elif [[ "$line" == Icon=* && -z "$icon" ]]; then
            icon="${line#Icon=}"
        elif [[ "$line" == NoDisplay=* ]]; then
            nodisplay="${line#NoDisplay=}"
        elif [[ "$line" == Categories=* && -z "$categories" ]]; then
            categories="${line#Categories=}"
        fi
    done < "$f"

    [ "$type"      != "Application" ] && return
    [ "$nodisplay" == "true"        ] && return
    [[ "$categories" == *"AudioPlugin"* ]]      && return
    [[ "$(basename "$f")" == in.lsp_plug.* ]]   && return
    [ -z "$name"  ] && return
    [ -z "$exec_" ] && return

    exec_=$(echo "$exec_" | sed 's/ *%[uUfFdDnNickvm]//g; s/ *@@[^ ]*//g; s/ *--file-forwarding//; s/ *-- *$//')

    local iconpath
    iconpath=$(resolve_icon "$icon")

    echo "$name|$exec_|$iconpath|$(basename "$f" .desktop)"
}

{
    # Added missing standard directories (local, snapd)
    app_dirs=(
        "/usr/share/applications"
        "/usr/local/share/applications"
        "$HOME/.local/share/applications"
        "/var/lib/flatpak/exports/share/applications"
        "$HOME/.local/share/flatpak/exports/share/applications"
        "/var/lib/snapd/desktop/applications"
    )

    for d in "${app_dirs[@]}"; do
        if [ -d "$d" ]; then
            for f in "$d"/*.desktop; do
                [ -f "$f" ] && parse_desktop "$f"
            done
        fi
    done
} | sort -f | awk -F'|' '{ key=tolower($1); if (!seen[key]++) print $0 }'
