export CHROME_EXECUTABLE=google-chrome-stable
# flutter + dart come from the flutter-bin package; a git checkout in ~/flutter wins if present
if [ -d "$HOME/flutter/bin" ]; then
  export FLUTTER_HOME="$HOME/flutter"
  export PATH="$FLUTTER_HOME/bin:$PATH"
fi
export PATH="$PATH":"$HOME/.pub-cache/bin"
