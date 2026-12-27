#!/bin/bash

# Налаштування лімітів (у відсотках)
WARNING_LEVEL=15
CRITICAL_LEVEL=8

while true; do
    # Отримуємо статус батареї та відсоток заряду за допомогою acpi
    BATTERY_INFO=$(acpi -b)
    
    # Якщо батарея підключена
    if [ -n "$BATTERY_INFO" ]; then
        # Витягуємо відсоток заряду (наприклад, 45)
        BATTERY_LEVEL=$(echo "$BATTERY_INFO" | grep -P -o '[0-9]+(?=%)')
        # Перевіряємо, чи батарея розряджається (Discharging)
        STATUS=$(echo "$BATTERY_INFO" | grep -o "Discharging")

        if [ "$STATUS" = "Discharging" ]; then
            if [ "$BATTERY_LEVEL" -le "$CRITICAL_LEVEL" ]; then
                # Критичне сповіщення (червоне, не зникає самостійно)
                notify-send -u critical "КРИТИЧНИЙ ЗАРЯД!" "Батарея розряджена до ${BATTERY_LEVEL}%. Терміново підключіть зарядний пристрій!"
            elif [ "$BATTERY_LEVEL" -le "$WARNING_LEVEL" ]; then
                # Звичайне попередження
                notify-send -u normal "Низький заряд батареї" "Залишилось лише ${BATTERY_LEVEL}% заряду."
            fi
        fi
    fi
    
    # Перевіряти кожні 60 секунд
    sleep 60
done
