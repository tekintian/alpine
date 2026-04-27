#!/bin/bash
# Test script for Xdebug environment variable control
# This simulates the entrypoint logic

echo "=== Testing Xdebug Environment Variable Control ==="
echo ""

# Mock functions
php() {
    if [ "$1" = "-m" ]; then
        # Simulate PHP modules output
        if [ -f /tmp/xdebug_enabled ]; then
            echo "xdebug"
        fi
        echo "redis"
        echo "mongodb"
    fi
}

docker-php-ext-enable() {
    echo "  → Enabling $1 extension..."
    touch /tmp/xdebug_enabled
}

docker-php-ext-disable() {
    echo "  → Disabling $1 extension..."
    rm -f /tmp/xdebug_enabled
}

find() {
    # Simulate xdebug.so exists
    if [[ "$*" == *"xdebug.so"* ]]; then
        echo "/usr/local/lib/php/extensions/xdebug.so"
    fi
}

grep() {
    if [ -f /tmp/xdebug_enabled ] && [[ "$*" == *"xdebug"* ]]; then
        return 0
    fi
    return 1
}

# Test Case 1: Enable Xdebug
echo "Test 1: Enable Xdebug (PHP_XDEBUG_ENABLED=1)"
echo "---"
export PHP_XDEBUG_ENABLED=1
rm -f /tmp/xdebug_enabled

if [ "${PHP_XDEBUG_ENABLED:-0}" = "1" ]; then
    if find /usr/local/lib/php/extensions -name "xdebug.so" -type f 2>/dev/null | grep -q .; then
        if ! php -m 2>/dev/null | grep -qi xdebug; then
            echo "🔧 Enabling Xdebug via environment variable..."
            docker-php-ext-enable xdebug 2>/dev/null || true
            echo "✅ Xdebug enabled successfully"
        else
            echo "✅ Xdebug is already enabled"
        fi
    fi
fi
echo ""

# Test Case 2: Xdebug already enabled
echo "Test 2: Xdebug already enabled (PHP_XDEBUG_ENABLED=1)"
echo "---"
export PHP_XDEBUG_ENABLED=1

if [ "${PHP_XDEBUG_ENABLED:-0}" = "1" ]; then
    if find /usr/local/lib/php/extensions -name "xdebug.so" -type f 2>/dev/null | grep -q .; then
        if ! php -m 2>/dev/null | grep -qi xdebug; then
            echo "🔧 Enabling Xdebug via environment variable..."
            docker-php-ext-enable xdebug 2>/dev/null || true
            echo "✅ Xdebug enabled successfully"
        else
            echo "✅ Xdebug is already enabled"
        fi
    fi
fi
echo ""

# Test Case 3: Disable Xdebug
echo "Test 3: Disable Xdebug (PHP_XDEBUG_ENABLED=0)"
echo "---"
export PHP_XDEBUG_ENABLED=0
touch /tmp/xdebug_enabled  # Simulate xdebug is enabled

if [ "${PHP_XDEBUG_ENABLED:-0}" = "1" ]; then
    echo "Should not enable"
else
    if [ "${PHP_XDEBUG_ENABLED}" = "0" ] && php -m 2>/dev/null | grep -qi xdebug; then
        echo "🔧 Disabling Xdebug via environment variable..."
        docker-php-ext-disable xdebug 2>/dev/null || true
        echo "✅ Xdebug disabled successfully"
    fi
fi
echo ""

# Test Case 4: Default (no env var)
echo "Test 4: Default behavior (no PHP_XDEBUG_ENABLED set)"
echo "---"
unset PHP_XDEBUG_ENABLED

if [ "${PHP_XDEBUG_ENABLED:-0}" = "1" ]; then
    echo "Should not enable"
else
    if [ "${PHP_XDEBUG_ENABLED}" = "0" ] && php -m 2>/dev/null | grep -qi xdebug; then
        echo "Should not disable"
    else
        echo "✅ No action taken (default behavior)"
    fi
fi
echo ""

# Cleanup
rm -f /tmp/xdebug_enabled

echo "=== All tests completed ==="
