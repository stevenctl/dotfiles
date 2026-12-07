#!/usr/bin/env bash
# Interactive: log in to GitHub and register an SSH key. gh comes from core/packages.toml.
gh auth status --hostname github.com || gh auth login --hostname github.com --scopes admin:public_key --web -p ssh
