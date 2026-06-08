#!/bin/bash

# The cli program to update a minecraft instance to a new version

INVOCATION_DIR=$(pwd)
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
cd "${SCRIPT_DIR}/../"
source ./common/utils.sh

# Load variables
if [ ! -f "./load_config.sh" ]; then
  echo "[ERROR] load_config.sh not found in the script directory." >&2
  exit 1
fi
# source ./load_config.sh

# Check for required commands
check_prerequisites gum ferium

select_header=$(colorize_output "Select the minecraft instance directory to update:" "yellow")
search_dir="${INVOCATION_DIR}"
while true; do
    search_dir=$(gum file --all --directory --padding="2 0 0 0" \
    --header="$select_header" "${search_dir}")
    dialog_exit_code="$?"
    [ "$dialog_exit_code" != 0 ] && echo "Aborting..." && exit 1
    # check if mmc-pack.json file exists
    if [ -f "${search_dir}/mmc-pack.json" ] && [ -f "${search_dir}/instance.cfg" ]; then
        OLD_INSTANCE_DIR="$search_dir"
        break
    else
        select_header=$(colorize_output "Directory '$(basename "$search_dir")' is not a MultiMC instance!" "red")
        search_dir=$(dirname "$search_dir")
    fi
done

select_header=$(colorize_output "Select the newly created minecraft instance directory:" "yellow")
search_dir=$(dirname "${OLD_INSTANCE_DIR}")
while true; do
    search_dir=$(gum file --all --directory --padding="2 0 0 0" \
    --header="$select_header" "${search_dir}")
    dialog_exit_code="$?"
    [ "$dialog_exit_code" != 0 ] && echo "Aborting..." && exit 1
    # check if mmc-pack.json and instance.cfg files exists
    if [ -f "${search_dir}/mmc-pack.json" ] && [ -f "${search_dir}/instance.cfg" ]; then
    # if [ -f "${search_dir}/instance.cfg" ]; then
        NEW_INSTANCE_DIR="$search_dir"
        break
    else
        select_header=$(colorize_output "Directory '$(basename "$search_dir")' is not a MultiMC instance!" "red")
        search_dir=$(dirname "$search_dir")
    fi
done

# Retrieve old and new versions
old_mc_version=$(jq -rc '.components[] | select(.uid=="net.minecraft") | .version' "${OLD_INSTANCE_DIR}/mmc-pack.json")
old_fabric_version=$(jq -rc '.components[] | select(.uid=="net.fabricmc.fabric-loader") | .version' "${OLD_INSTANCE_DIR}/mmc-pack.json")
old_instance_name=$(grep '^name=' "${OLD_INSTANCE_DIR}/instance.cfg" | cut -d'=' -f2-)
new_mc_version=$(jq -rc '.components[] | select(.uid=="net.minecraft") | .version' "${NEW_INSTANCE_DIR}/mmc-pack.json")
new_fabric_version=$(jq -rc '.components[] | select(.uid=="net.fabricmc.fabric-loader") | .version' "${NEW_INSTANCE_DIR}/mmc-pack.json")
new_instance_name=$(grep '^name=' "${NEW_INSTANCE_DIR}/instance.cfg" | cut -d'=' -f2-)

old_col="red"
new_col="green"
desc_col="cyan"
lines=()
lines+=("Updating from instance $(colorize_output "'$old_instance_name'" "$old_col")")
lines+=("$(colorize_output "→ '$new_instance_name'" "$new_col")")
gum confirm "$(
    echo -e \
        "Updating from instance $(colorize_output "'$old_instance_name'" "$old_col") \
$(colorize_output "→ '$new_instance_name'" "$new_col")\n\n\
$(colorize_output "Minecraft version: " "$desc_col")\
$(colorize_output "$old_mc_version" "$old_col") \
$(colorize_output "→ $new_mc_version" "$new_col")\n\
$(colorize_output "Fabric version: " "$desc_col")\
$(colorize_output "$old_fabric_version" "$old_col") \
$(colorize_output "→ $new_fabric_version" "$new_col")"
)" || exit 1

# Create a modpack for the old instance and install them to the new one

# Possible Minecraft folder names to check
MC_DIRS=(".minecraft" "minecraft")

base_dir=""
mods_dir=""

# Find the first existing Minecraft directory
for dir in "${MC_DIRS[@]}"; do
    if [ -d "${NEW_INSTANCE_DIR}/${dir}" ]; then
        base_dir="${NEW_INSTANCE_DIR}/${dir}"
        break
    fi
done

# Fail if none found
if [ -z "$base_dir" ]; then
    echo "[ERROR] Failed to find Minecraft directory."
    exit 1
fi

# Create mods folder and resolve path
mods_dir="${base_dir}/mods"
mkdir -p "$mods_dir"
mod_folder=$(realpath "$mods_dir")

# packwiz init --reinit \
#     --name "$new_instance_name"
#     --author client-mgr \
#     --modloader fabric \
#     --fabric-version "$new_fabric_version" \
#     --mc-version "$new_mc_version" \
#     --pack-file "${new_instance_name}.toml"
ferium profile delete "$new_instance_name" >/dev/null 2>&1
if ! ferium profile create \
    --name "$new_instance_name" \
    --game-version "$new_mc_version" \
    --mod-loader fabric \
    --output-dir "$mod_folder" \
; then
    echo "[ERROR] Failed to create the ferium profile.";
    exit 1
fi
ferium scan --platform modrinth --directory "${OLD_INSTANCE_DIR}/.minecraft/mods" --force
ferium install
read -p "The output above shows the status of each mod in the new version. You can step in and manually
add/remove mods from '$mod_folder'. When you are done, just press enter and the script will [continue]: "

src="${OLD_INSTANCE_DIR}/.minecraft"
dest="${NEW_INSTANCE_DIR}/.minecraft"
copy_files=("config" "Distant_Horizons_server_data" "options.txt" "resource_packs" "saves" "schematics" \
"servers.dat" "servers.dat_old" "shaderpacks" "texturepacks" "xaero")
for copy_item in "${copy_files[@]}"; do
    if [ -e "${src}/${copy_item}" ]; then
        cp -r "${src}/${copy_item}" "${dest}/"
        echo "Copied: $copy_item"
    else
        echo "Skipping (not found): $copy_item"
    fi
done

echo "Sucessfully updated the new instance!"
exit 0
