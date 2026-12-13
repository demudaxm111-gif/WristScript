import json
import os
from pathlib import Path

def main():
    try:
        secret = json.loads(os.environ["WRISTSCRIPT_PERSONAL"])
        password, rows = secret["password"], secret["lessons"]
        assert isinstance(password, str) and len(password) >= 24
        assert isinstance(rows, list) and 1 <= len(rows) <= 100
        for row in rows:
            assert type(row["day"]) is int and 1 <= row["day"] <= 7
            assert type(row["start"]) is int and type(row["end"]) is int
            assert 0 <= row["start"] < row["end"] < 1440
            assert all(isinstance(row[k], str) for k in ("subject", "room", "icon"))
            assert 0 < len(row["subject"]) <= 60 and len(row["room"]) <= 24
        path = Path("FreeShared/PersonalSchedule.json")
        path.write_text(json.dumps(rows, ensure_ascii=False), encoding="utf-8")
        password_file = Path(os.environ["RUNNER_TEMP"]) / "wristscript-password"
        password_file.touch(mode=0o600)
        password_file.write_text(password, encoding="utf-8")
        print("Personal schedule validated.")
    except Exception:
        raise SystemExit("Set the valid WRISTSCRIPT_PERSONAL repository secret.") from None

if __name__ == "__main__":
    main()
