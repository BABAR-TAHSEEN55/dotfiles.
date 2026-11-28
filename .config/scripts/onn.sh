

#!/usr/bin/bash



# file_name=$(echo "$1" | tr ' ' '-')
formatted_file_name=$(date "+%Y-%m-%d").md
cd "$HOME/Documents/SuhoVault/Design-Engineering-Journey/logs/"
touch "${formatted_file_name}"
nvim "${formatted_file_name}"
