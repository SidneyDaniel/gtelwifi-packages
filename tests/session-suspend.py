"""No tablet access. Exercise both wake paths and failed preflight."""
from pathlib import Path
from unittest.mock import patch
import io
import runpy
import subprocess as sp
import tempfile

bridge = runpy.run_path(str(Path(__file__).resolve().parents[1] / "recipes/gtelwifi-session/gtelwifi-suspend"))
ready = "Event code 116 (KEY_POWER)\nTesting ...\n"
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    (root / ".cache/gtelwifi").mkdir(parents=True)
    name = root / "event0/device/name"
    name.parent.mkdir(parents=True)
    name.write_text("sci-keypad")
    for data, check, expected in [
        (ready, True, 0), ("", False, 0), (ready, False, 3),
        (ready + "Event: code 116 (KEY_POWER), value 1\n", False, 3)
    ]:
        with patch.object(Path, "home", return_value=root), patch.object(
            Path, "glob", return_value=[name]
        ), patch.object(sp, "Popen") as reader, patch.object(sp, "run") as run:
            reader.return_value.stdout = io.StringIO(data)
            try:
                bridge["suspend"](check)
            except SystemExit:
                assert not data
            assert run.call_count == expected
            if expected:
                calls = run.call_args_list
                assert calls[0].args[0][-2:] == ["loginctl", "suspend"]
                assert calls[1].args[0][-1] == "/sys/power/state"
                assert calls[1].kwargs["input"] == "on\n"
                assert calls[2].args[0][-1] == "/sys/power/wait_for_fb_wake"
print("4 checks passed")
