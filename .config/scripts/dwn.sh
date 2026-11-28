#!/usr/bin/bash

if [ -z "$1" ]; then
    echo "Usage: $0 <youtube-url>"
    exit 1
fi

yt-dlp --no-playlist -f "ba[ext=m4a]" --embed-chapters --embed-metadata --embed-thumbnail "$1"
