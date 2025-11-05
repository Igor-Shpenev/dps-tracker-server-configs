#!/bin/bash

# Быстрое применение оптимизированной Nginx конфигурации
# Запуск: sudo bash QUICK-APPLY.sh

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}================================================${NC}"
echo -e "${GREEN}  Применение оптимизированной Nginx конфигурации${NC}"
echo -e "${GREEN}================================================${NC}"
echo ""

# Проверка прав
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}❌ Запустите с sudo: sudo bash $0${NC}"
    exit 1
fi

# Определяем директорию конфига
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NEW_CONFIG="$SCRIPT_DIR/nginx-optimized.conf"

if [ ! -f "$NEW_CONFIG" ]; then
    echo -e "${RED}❌ Файл nginx-optimized.conf не найден в $SCRIPT_DIR${NC}"
    exit 1
fi

echo -e "${YELLOW}📁 Новая конфигурация: $NEW_CONFIG${NC}"
echo ""

# Поиск текущего конфига
POSSIBLE_PATHS=(
    "/etc/nginx/sites-available/app.gde-dps.ru"
    "/etc/nginx/conf.d/app.gde-dps.ru.conf"
    "/etc/nginx/vhosts-configs/app.gde-dps.ru.conf"
)

CURRENT_CONFIG=""
for path in "${POSSIBLE_PATHS[@]}"; do
    if [ -f "$path" ]; then
        CURRENT_CONFIG="$path"
        break
    fi
done

if [ -z "$CURRENT_CONFIG" ]; then
    echo -e "${RED}❌ Текущий конфиг Nginx не найден${NC}"
    echo "Проверьте пути:"
    for path in "${POSSIBLE_PATHS[@]}"; do
        echo "  - $path"
    done
    exit 1
fi

echo -e "${YELLOW}📄 Текущий конфиг: $CURRENT_CONFIG${NC}"
echo ""

# Создаем бэкап
BACKUP_FILE="${CURRENT_CONFIG}.backup-$(date +%Y%m%d-%H%M%S)"
echo -e "${YELLOW}💾 Создание бэкапа: $BACKUP_FILE${NC}"
cp "$CURRENT_CONFIG" "$BACKUP_FILE"
echo -e "${GREEN}✅ Бэкап создан${NC}"
echo ""

# Копируем новый конфиг
echo -e "${YELLOW}📋 Копирование новой конфигурации...${NC}"
cp "$NEW_CONFIG" "$CURRENT_CONFIG"
echo -e "${GREEN}✅ Конфигурация скопирована${NC}"
echo ""

# Тестируем конфигурацию
echo -e "${YELLOW}🧪 Тестирование конфигурации Nginx...${NC}"
if nginx -t 2>&1; then
    echo -e "${GREEN}✅ Конфигурация корректна${NC}"
    echo ""

    # Перезагружаем Nginx
    echo -e "${YELLOW}🔄 Перезагрузка Nginx...${NC}"
    systemctl reload nginx
    echo -e "${GREEN}✅ Nginx перезагружен${NC}"
    echo ""

    # Проверка статуса
    if systemctl is-active --quiet nginx; then
        echo -e "${GREEN}✅ Nginx работает${NC}"
    else
        echo -e "${RED}❌ Nginx не запущен!${NC}"
        echo "Восстанавливаем бэкап..."
        cp "$BACKUP_FILE" "$CURRENT_CONFIG"
        systemctl restart nginx
        exit 1
    fi

else
    echo -e "${RED}❌ Ошибка в конфигурации!${NC}"
    echo "Восстанавливаем бэкап..."
    cp "$BACKUP_FILE" "$CURRENT_CONFIG"
    echo -e "${YELLOW}⚠️ Бэкап восстановлен${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}================================================${NC}"
echo -e "${GREEN}  ✅ Конфигурация успешно применена!${NC}"
echo -e "${GREEN}================================================${NC}"
echo ""
echo "Что изменилось:"
echo "  ✅ HTTP/2 включен"
echo "  ✅ Gzip сжатие работает (кроме SSE)"
echo "  ✅ Статика кешируется на 365 дней"
echo "  ✅ Upstream с keepalive"
echo "  ✅ Буферизация оптимизирована"
echo ""
echo "Проверьте работу:"
echo "  1. Откройте https://app.gde-dps.ru"
echo "  2. F12 → Network → Protocol должно быть 'h2'"
echo "  3. Статика должна кешироваться (from cache)"
echo ""
echo "Бэкап сохранен в:"
echo "  $BACKUP_FILE"
echo ""
echo "Логи Nginx:"
echo "  sudo tail -f /var/www/httpd-logs/app.gde-dps.ru.error.log"
echo ""
