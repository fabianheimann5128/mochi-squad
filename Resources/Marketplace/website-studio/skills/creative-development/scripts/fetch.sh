#!/bin/bash
# Puts libraries and fonts into a site as files, so the finished site loads nothing from third parties.
#
#   fetch.sh libs <site>                           GSAP (+ScrollTrigger, SplitText, Flip, DrawSVG, MorphSVG, CustomEase,
#                                                  MotionPath, Observer, ScrollTo), Lenis → <site>/assets/vendor
#   fetch.sh three <site>                          three.js (module build) → <site>/assets/vendor/three
#   fetch.sh lib <name> <site>                     one more library as a single file → <site>/assets/vendor/<name>.js:
#                                                  postprocessing (bloom, DOF, grain; imports 'three'), troika-text (SDF
#                                                  text in 3D; imports 'three'), ogl (light WebGL for image effects),
#                                                  theatre (Theatre.js core: timeline choreography), culori (OKLCH colour)
#   fetch.sh polyhaven search <hdris|textures|models> <word>    CC0 assets from Poly Haven matching a word
#   fetch.sh polyhaven hdri|texture|model <id> <site> [1k|2k|4k] → <site>/assets/{hdri,tex,models}
#   fetch.sh google <font-id> <variants> <site>    Google Font as woff2, e.g. fetch.sh google fraunces regular,600,700 site
#   fetch.sh fontshare <slug> <site>               Fontshare font (woff2 + licence), e.g. fetch.sh fontshare satoshi site
#   fetch.sh photo <unsplash-id> <site> [width] [name]   a photo under the Unsplash licence → <site>/assets/img
#   fetch.sh candidates <folder> <id> [<id> …]     small previews (600 px) to compare before choosing
#
# Versions are pinned; change them here, never at runtime. Needs curl and unzip (macOS has both).
set -euo pipefail

GSAP=3.15.1
LENIS=1.3.30
THREE=0.187.0
POSTPROCESSING=6.39.6
TROIKA=0.54.0
OGL=1.0.11
THEATRE=0.7.2
CULORI=4.0.2
CDN=https://cdn.jsdelivr.net/npm

die() { echo "$*" >&2; exit 1; }
get() { curl -fsSL --max-time 90 -A "mochi-squad-web-studio" -o "$2" "$1" || die "Could not download $1"; }
# Asks the Poly Haven API (CC0 assets) and prints JSON; https://polyhaven.com/our-api
ph() { curl -fsSL --max-time 30 -A "mochi-squad-web-studio" "https://api.polyhaven.com/$1" || die "Poly Haven did not answer: $1"; }

what=${1:-}; shift || true
case "$what" in
  libs)
    site=${1:?site folder}; out="$site/assets/vendor"; mkdir -p "$out"
    for f in gsap ScrollTrigger SplitText Flip DrawSVGPlugin MorphSVGPlugin CustomEase MotionPathPlugin Observer ScrollToPlugin; do get "$CDN/gsap@$GSAP/dist/$f.min.js" "$out/$f.min.js"; done
    get "$CDN/lenis@$LENIS/dist/lenis.min.js" "$out/lenis.min.js"
    get "$CDN/lenis@$LENIS/dist/lenis.css" "$out/lenis.css"
    printf 'GSAP %s (GreenSock standard no-charge licence, https://gsap.com/standard-license)\nLenis %s (MIT)\n' "$GSAP" "$LENIS" >> "$out/VERSIONS.txt"; sort -u -o "$out/VERSIONS.txt" "$out/VERSIONS.txt"
    echo "OK: GSAP $GSAP (+ScrollTrigger, SplitText, Flip, DrawSVG, MorphSVG, CustomEase, MotionPath, Observer, ScrollTo), Lenis $LENIS in $out" ;;
  lib)
    name=${1:?postprocessing | troika-text | ogl | theatre | culori}; site=${2:?site folder}; out="$site/assets/vendor"; mkdir -p "$out"
    case "$name" in
      postprocessing) get "$CDN/postprocessing@$POSTPROCESSING/build/index.js" "$out/postprocessing.js"; lic="postprocessing $POSTPROCESSING (Zlib)"; note="imports 'three' (import map)" ;;
      troika-text) get "https://esm.sh/troika-three-text@$TROIKA/X-ZXRocmVl/es2022/troika-three-text.bundle.mjs" "$out/troika-text.js"; lic="troika-three-text $TROIKA with bidi-js, webgl-sdf-generator, troika utils (MIT)"; note="imports 'three' (import map); fonts: give it a local .woff/.ttf URL" ;;
      ogl) get "$CDN/ogl@$OGL/+esm" "$out/ogl.js"; lic="OGL $OGL (Unlicense)"; note="standalone" ;;
      theatre) get "https://esm.sh/@theatre/core@$THEATRE/es2022/core.bundle.mjs" "$out/theatre.js"; lic="@theatre/core $THEATRE (Apache-2.0; never ship @theatre/studio, it is AGPL)"; note="standalone; author the timeline as JSON state, no studio on the live site" ;;
      culori) get "$CDN/culori@$CULORI/bundled/culori.min.mjs" "$out/culori.js"; lic="culori $CULORI (MIT)"; note="standalone; also usable in node for palette maths" ;;
      *) die "Unknown library: $name (postprocessing | troika-text | ogl | theatre | culori)" ;;
    esac
    grep -Eo 'from ?"(https?:|/)[^"]*"' "$out/$name.js" >/dev/null 2>&1 && die "$name would load code from the network at runtime; not shipped"
    printf '%s\n' "$lic" >> "$out/VERSIONS.txt"; sort -u -o "$out/VERSIONS.txt" "$out/VERSIONS.txt"
    echo "OK: $out/$name.js — $lic; $note" ;;
  polyhaven)
    sub=${1:?search | hdri | texture | model}; shift
    case "$sub" in
      search)
        kind=${1:?hdris | textures | models}; word=${2:?a word, e.g. studio, wood, sunset}
        [[ "$kind" =~ ^(hdris|textures|models)$ && "$word" =~ ^[A-Za-z0-9_-]+$ ]] || die "Kind: hdris, textures or models; word: letters, digits, _ and -"
        ph "assets?t=$kind" | python3 -c 'import sys, json
w = sys.argv[1].lower(); d = json.load(sys.stdin)
hits = [(k, v) for k, v in d.items() if w in k.lower() or w in " ".join(v.get("tags", []) + v.get("categories", [])).lower()]
for k, v in sorted(hits, key=lambda kv: -kv[1].get("download_count", 0))[:25]: print(k.ljust(42), ", ".join(v.get("categories", [])[:4]))
print(f"{len(hits)} matches; preview: https://polyhaven.com/a/<id>")' "$word" ;;
      hdri|texture|model)
        id=${1:?asset id from polyhaven search}; site=${2:?site folder}; res=${3:-1k}
        [[ "$id" =~ ^[A-Za-z0-9_-]+$ && "$res" =~ ^(1k|2k|4k)$ ]] || die "Id: letters, digits, _ and -; resolution: 1k, 2k or 4k"
        tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT; ph "files/$id" > "$tmp"
        if [[ $sub == hdri ]]; then dir=hdri; elif [[ $sub == texture ]]; then dir="tex/$id"; else dir="models/$id"; fi
        out="$site/assets/$dir"; mkdir -p "$out"
        python3 - "$sub" "$res" "$tmp" > "$tmp.list" <<'PY' || die "No $res files for $id"
import sys, json
sub, res, path = sys.argv[1], sys.argv[2], sys.argv[3]; d = json.load(open(path))
if sub == "hdri":
    print(d["hdri"][res]["hdr"]["url"] + " " + d["hdri"][res]["hdr"]["url"].rsplit("/", 1)[1])
elif sub == "texture":
    for m in ("Diffuse", "nor_gl", "Rough", "AO", "arm"):
        if m in d and res in d[m] and "jpg" in d[m][res]: u = d[m][res]["jpg"]["url"]; print(u + " " + u.rsplit("/", 1)[1])
else:
    g = d["gltf"][res]["gltf"]; print(g["url"] + " " + g["url"].rsplit("/", 1)[1])
    for name, f in g.get("include", {}).items(): print(f["url"] + " " + name)
PY
        while read -r url name; do [[ "$name" != *..* ]] || die "Odd file name: $name"; mkdir -p "$out/$(dirname "$name")"; get "$url" "$out/$name"; done < "$tmp.list"
        rm -f "$tmp.list"
        printf '%s  https://polyhaven.com/a/%s  CC0 (Poly Haven; credit optional, list it in CONTENT-SOURCES.md)\n' "$id" "$id" >> "$site/assets/CREDITS.txt"
        echo "OK: $id ($res) in $out:"; ls -R "$out" | head -20
        case "$sub" in hdri) echo "Load with three's HDRLoader (fetch.sh three-addon loaders/HDRLoader.js) → PMREMGenerator → scene.environment" ;;
                       model) echo "Load with fetch.sh three-addon loaders/GLTFLoader.js" ;; esac ;;
      *) die "polyhaven: search | hdri | texture | model" ;;
    esac ;;
  three)
    site=${1:?site folder}; out="$site/assets/vendor/three"; mkdir -p "$out"
    get "$CDN/three@$THREE/build/three.module.min.js" "$out/three.module.min.js"
    get "$CDN/three@$THREE/build/three.core.min.js" "$out/three.core.min.js"
    # The minified module still imports the unminified core by name; point it at the minified file we ship.
    sed -i '' 's#"\./three\.core\.js"#"./three.core.min.js"#g' "$out/three.module.min.js" 2>/dev/null || sed -i 's#"\./three\.core\.js"#"./three.core.min.js"#g' "$out/three.module.min.js"
    grep -q '"./three.core.js"' "$out/three.module.min.js" && die "three.module.min.js still points at three.core.js"
    printf 'three.js %s (MIT)\n' "$THREE" > "$out/VERSION.txt"
    echo "OK: three.js $THREE in $out — import from './assets/vendor/three/three.module.min.js'"
    echo "Add-ons (controls, loaders): fetch.sh three-addon <path under examples/jsm> <site>" ;;
  three-addon)
    path=${1:?e.g. loaders/GLTFLoader.js}; site=${2:?site folder}
    [[ "$path" =~ ^[A-Za-z0-9/_.-]+\.js$ && "$path" != *..* ]] || die "Not an add-on path: $path"
    base="$site/assets/vendor/three/addons"
    # The add-on and every add-on it imports by relative path (GLTFLoader needs utils/…), each once.
    queue=("$path"); done_list=" "
    while ((${#queue[@]})); do
      cur=${queue[0]}; queue=("${queue[@]:1}")
      [[ "$done_list" == *" $cur "* ]] && continue; done_list+="$cur "
      mkdir -p "$base/$(dirname "$cur")"; get "$CDN/three@$THREE/examples/jsm/$cur" "$base/$cur"
      for dep in $(grep -Eo "from ['\"]\.{1,2}/[A-Za-z0-9/_.-]+\.js['\"]" "$base/$cur" | sed -E "s/^from ['\"]//; s/['\"]$//"); do
        next=$(python3 -c 'import os,sys; print(os.path.normpath(os.path.join(os.path.dirname(sys.argv[1]), sys.argv[2])))' "$cur" "$dep")
        [[ "$next" != ..* && "$next" =~ ^[A-Za-z0-9/_.-]+\.js$ ]] && queue+=("$next")
      done
    done
    echo "OK:$done_list— they import 'three': point an import map at ./assets/vendor/three/three.module.min.js" ;;
  google)
    id=${1:?font id, e.g. fraunces}; variants=${2:?e.g. regular,700}; site=${3:?site folder}
    [[ "$id" =~ ^[a-z0-9-]+$ && "$variants" =~ ^[a-z0-9,]+$ ]] || die "Font id and variants: lower-case letters, digits, - and ,"
    out="$site/assets/fonts"; mkdir -p "$out"; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    get "https://gwfh.mranftl.com/api/fonts/$id?download=zip&subsets=latin,latin-ext&variants=$variants&formats=woff2" "$tmp/f.zip"
    unzip -q -o "$tmp/f.zip" -d "$tmp/x"; find "$tmp/x" -name '*.woff2' -exec cp {} "$out/" \;
    echo "OK: $(ls "$out" | grep -c "$id") files in $out (SIL Open Font License; list the font in CONTENT-SOURCES.md)"
    ls "$out" | grep "$id" ;;
  fontshare)
    slug=${1:?font slug, e.g. satoshi}; site=${2:?site folder}
    [[ "$slug" =~ ^[a-z0-9-]+$ ]] || die "Slug: lower-case letters, digits and -"
    out="$site/assets/fonts"; mkdir -p "$out"; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    get "https://api.fontshare.com/v2/fonts/download/$slug" "$tmp/f.zip"
    unzip -q -o "$tmp/f.zip" -d "$tmp/x"
    find "$tmp/x" -path '*WEB*' \( -name '*.woff2' -o -name '*.woff' \) -exec cp {} "$out/" \;   # .woff for troika 3D text
    find "$tmp/x" -iname '*licen*' -type f -exec cp {} "$out/$slug-LICENSE.txt" \; -quit
    echo "OK: $slug in $out (Fontshare free font licence, file $slug-LICENSE.txt; list it in CONTENT-SOURCES.md)"
    ls "$out" | grep -i "$slug" | head -20 ;;
  photo)
    id=${1:?unsplash photo id (the part after the last - in its URL)}; site=${2:?site folder}; width=${3:-2400}; name=${4:-$id}
    [[ "$id" =~ ^[A-Za-z0-9_-]{6,20}$ && "$width" =~ ^[0-9]{3,4}$ ]] || die "Id: the Unsplash photo id; width: 3–4 digits"
    [[ "$name" == "$id" || "$name" =~ ^[a-z0-9-]+$ ]] || die "Name: lower-case letters, digits and -"
    out="$site/assets/img"; mkdir -p "$out"
    get "https://unsplash.com/photos/$id/download?w=$width" "$out/$name.jpg"
    printf '%s.jpg  https://unsplash.com/photos/%s  Unsplash licence (free to use; credit the photographer in CONTENT-SOURCES.md)\n' "$name" "$id" >> "$out/CREDITS.txt"
    echo "OK: $out/$name.jpg ($(du -k "$out/$name.jpg" | cut -f1) KB). Convert to WebP and size it for the layout before shipping." ;;
  candidates)
    folder=${1:?folder for previews}; shift; mkdir -p "$folder"
    for id in "$@"; do [[ "$id" =~ ^[A-Za-z0-9_-]{6,20}$ ]] || die "Not an Unsplash id: $id"; get "https://unsplash.com/photos/$id/download?w=600" "$folder/$id.jpg"; done
    echo "OK: $# previews in $folder — open them and choose one consistent series (same light, grade, lens)." ;;
  *) sed -n '2,20p' "$0"; exit 2 ;;
esac
