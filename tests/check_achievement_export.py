"""Ensure badges work before the optional game pack arrives, without shipping originals."""
from pathlib import Path
import importlib.util

root = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("game_pack", root / "tools/export_game_pack.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
exclude, _ = module.main_preset_filters((root / "export_presets.cfg").read_text(encoding="utf-8"))
originals = list((root / "assets/ui/trickcal/achievements").glob("*.png"))
runtime = list((root / "assets/ui/trickcal/achievement_runtime").glob("*.png"))
assert len(originals) == 31
assert len(runtime) == 32
for source in originals:
    assert module.excluded_by_main(source.relative_to(root).as_posix(), exclude), source
for asset in runtime:
    path = asset.relative_to(root).as_posix()
    assert path.startswith(module.ALWAYS_CORE_PREFIXES), asset
    assert not module.excluded_by_main(path, exclude), asset
print("ACHIEVEMENT_EXPORT_OK: 31 originals excluded, 32 compiled textures available in menu core")
