# Copy a file or stdin to the terminal's clipboard. OSC 52, so it works over ssh.
clip() {
  printf '\e]52;c;%s\a' "$(cat -- "$@" | base64 | tr -d '\n')" > /dev/tty
}
