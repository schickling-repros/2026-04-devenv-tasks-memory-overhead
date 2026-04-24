{ ... }: {
  tasks."demo:sleep" = {
    exec = ''
      echo "child pid: $$"
      sleep 30
    '';
  };
}
