#!/bin/bash

# Перевіряємо ТІЛЬКИ запущену програму користувача
if pgrep -u $USER -x redshift > /dev/null; then
    echo "4000K"
else
    echo " Off"
fi

case "$1" in
    toggle)
        if pgrep -u $USER -x redshift > /dev/null; then
            killall redshift
        else
            redshift &
        fi
        ;;
esac

