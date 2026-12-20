"""Exercise the idle policy without accessing real X11, sysfs or suspend."""
import runpy
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock, patch

with TemporaryDirectory() as directory, patch.object(Path, "home", return_value=Path(directory)):
    run = runpy.run_path(str(Path(__file__).resolve().parents[1] / "recipes/gtelwifi-session/gtelwifi-power"))["run"]
    env = run.__globals__
    env["cpu"] = Path(directory) / "scaling_max_freq"
    env["cpu"].write_text("1300000")
    env["cpu"].with_name("scaling_min_freq").write_text("1300000")
    env["write"] = lambda path, value: path.write_text(str(value))
    env["eco"].touch()
    env["auto"].touch()
    screen = Mock()
    env["Screen"] = lambda: screen
    env["safe_to_suspend"] = Mock(side_effect=[False, True])
    screen.idle.return_value = 301
    def blank(tick):
        assert env["cpu"].read_text() == "1000000"
        assert env["safe_to_suspend"].call_count == 1
        assert tick()
        assert not tick()  # only one request per idle period
    screen.blank.side_effect = blank
    with patch("subprocess.run") as request, patch("time.sleep", side_effect=SystemExit):
        try:
            run()
        except SystemExit:
            pass
        assert request.call_count == 1
        assert request.call_args.args[0][-1] == "--suspend"
        assert env["cpu"].read_text() == "1300000"
        assert env["cpu"].with_name("scaling_min_freq").read_text() == "768000"
print("eco, idle guard, one-shot suspend and restore passed")
