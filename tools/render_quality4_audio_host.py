"""Assemble sequential source assets at selected app gains, not an iOS session mix."""
import argparse
import array
from pathlib import Path
import subprocess
import wave

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/art/proof/native-aaa-quality4/completion-cues-host.wav"
RATE = 48000

# Each tuple: label, repo-relative source, requested gain, requested playback rate.
CUES = (
    ("Bakery delivery", "App/Resources/Games/Bakery/yay.wav", .72, 1),
    ("Ice Cream order", "App/Resources/Games/IceCream/yay.wav", .90, 1),
    ("Pizza delivery", "App/Resources/Games/Pizza/yay.wav", .72, 1),
    ("Potion Lab rare brew", "App/Resources/Games/PotionLab/cork.wav", .84, 1),
    ("Fairies tea", "App/Resources/Sounds/note2.wav", .55, 1),
    ("Dress Up runway", "App/Resources/Sounds/note4.wav", .55, 1),
    ("Salon portrait shutter", "App/Resources/Games/Salon/shutter.wav", .62, 1),
    ("Spa towel finish", "App/Resources/Games/Spa/chime.wav", .55, 1),
    ("Pet Vet healed", "App/Resources/Games/PetVet/healed.wav", .58, 1),
    ("Garden farm stand", "App/Resources/Games/Garden/basket.wav", .42, 1),
    ("Aquarium completion", "App/Resources/Games/Aquarium/chime.wav", .52, 1),
)


def sample(file, rate):
    source = ROOT / file
    command = ["ffmpeg","-hide_banner","-loglevel","error","-i",str(source),"-vn",
               "-af",f"aresample={RATE},asetrate={round(RATE*rate)},aresample={RATE}",
               "-ac","1","-c:a","pcm_f32le","-f","f32le","-"]
    floats = array.array("f")
    floats.frombytes(subprocess.run(command,check=True,stdout=subprocess.PIPE).stdout)
    return floats


def check_source():
    games = ROOT / "App/Sources/Games"
    bakery = (games/"Bakery/BakeryGame.swift").read_text(encoding="utf-8")
    terminal = bakery.split("deadline: .now() + 2.2)",1)[1].split("let matched",1)[0]
    assert "guard servingID == serving, phase == .eating, isActive else { return }" in terminal
    assert "servingID = nil" in terminal
    assert "if !reduceMotion {" in bakery.split("hearts = reduceMotion ? 0 : 2 + stars * 2",1)[1].split("jarBounce = true",1)[0]
    assert "BakerySound.shared.play(.yay, volume: 0.72)" in bakery
    pizza = (games/"Pizza/PizzaSim.swift").read_text(encoding="utf-8")
    terminal = pizza.split("if allEaten {",1)[1].split("if demo && !paidThisPizza",1)[0]
    assert terminal.count(".play(") == 1 and "play(.yay, volume: 0.72)" in terminal
    print("Source guards: Bakery current serving + quiet-motion jar; Pizza single finish voice")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--check",action="store_true")
    args = cli.parse_args()
    check_source()
    assert CUES, "Record actual selections before issuing proof"
    rendered = array.array("h", [0]) * (RATE//4)
    for label,file,gain,pitch in CUES:
        floats = sample(file,pitch)
        peak = max(abs(v) for v in floats)
        adjusted = peak*gain
        assert floats and 0 < adjusted < 1, (label,adjusted)
        at = len(rendered)/RATE
        rendered.extend(round(v*gain*32767) for v in floats)
        print(f"{at:6.3f}–{len(rendered)/RATE:6.3f}s  {label}: {Path(file).name} gain {gain:.3f} rate {pitch:.3f} rendered peak {adjusted:.3f}")
        rendered.extend(array.array("h",[0])*(RATE*3//4))
    if args.check:
        return
    OUT.parent.mkdir(parents=True,exist_ok=True)
    with wave.open(str(OUT),"wb") as wav:
        wav.setparams((1,2,RATE,0,"NONE","not compressed"))
        wav.writeframes(rendered.tobytes())
    print(f"{OUT.relative_to(ROOT)}: {len(rendered)/RATE:.3f}s, {OUT.stat().st_size} bytes")


if __name__ == "__main__":
    main()
