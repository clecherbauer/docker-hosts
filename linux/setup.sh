#!/usr/bin/env bash
set -e

DOCKER_HOSTS_BINARY_ROOT="/usr/local/bin"
DOCKER_HOSTS_BINARY="docker-hosts"

if [ "$EUID" -ne 0 ]
    then echo "Please run this script as root"
    exit
fi

function install() {
    if [ $("systemctl status docker-hosts") ]; then
        uninstall
    fi
    chmod +x "$DOCKER_HOSTS_BINARY"
    cp ./"$DOCKER_HOSTS_BINARY" "$DOCKER_HOSTS_BINARY_ROOT"
    cp docker-hosts.service /etc/systemd/system
    systemctl enable docker-hosts.service
    systemctl start docker-hosts.service
}

function uninstall() {
    systemctl stop docker-hosts.service
    systemctl disable
    systemctl daemon-reload
    rm "$DOCKER_HOSTS_BINARY"
}

if [ "$1" == "install" ]; then
    install
fi

if [ "$1" == "uninstall" ]; then
    uninstall
fi