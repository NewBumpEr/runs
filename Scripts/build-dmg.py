import sys
from pathlib import Path

from dmgbuild import build_dmg
from ds_store import DSStore
from mac_alias import Alias


def build_installer(app: Path, output: Path) -> None:
    mount_dir = None

    def remember_mount(mount_point, _settings):
        nonlocal mount_dir
        mount_dir = Path(mount_point)

    def set_finder_background(event):
        if event["type"] != "operation::finished" or event["operation"] != "dsstore::create":
            return

        # Keep the background inside the signed app so Finder only shows the two install items.
        asset = mount_dir / app.name / "Contents/Resources/InstallerBackground.tiff"
        with DSStore.open(str(mount_dir / ".DS_Store")) as store:
            view = store["."]["icvp"]
            view["backgroundType"] = 2
            view["backgroundImageAlias"] = Alias.for_file(str(asset)).to_bytes()
            store["."]["icvp"] = view

    build_dmg(str(output), "Runs", settings={
        "files": [str(app)],
        "symlinks": {"Applications": "/Applications"},
        "icon_locations": {app.name: (177, 205), "Applications": (463, 205)},
        # The 340 pt artwork needs room below Finder's title and status bars.
        "window_rect": ((160, 140), (640, 400)),
        "icon_size": 94,
        "text_size": 13,
        "format": "UDZO",
        "create_hook": remember_mount,
    }, callback=set_finder_background)


if __name__ == "__main__":
    build_installer(Path(sys.argv[1]), Path(sys.argv[2]))
