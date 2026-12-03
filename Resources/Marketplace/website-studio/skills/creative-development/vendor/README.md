# Third-party references in this skill

Copied as Markdown only (no scripts, no binaries), unchanged except that each `SKILL.md` was renamed after its
skill. Pinned to the commit below; never updated automatically.

| Folder | Source | Commit | Licence |
|---|---|---|---|
| `awwwards/` | https://github.com/juliobsz/skills (`awwwards/references`) | 65131d3 | MIT (`awwwards/LICENSE`) |
| `gsap/` | https://github.com/greensock/gsap-skills | aed9cfd | MIT (`gsap/LICENSE`) |
| `threejs/` | https://github.com/CloudAI-X/threejs-skills (without react-three-fiber) | 0e18186 | MIT (`threejs/LICENSE`) |
| `frontend-design/` | https://github.com/anthropics/skills (`skills/frontend-design`) | 6e83444 | Apache-2.0 (`frontend-design/LICENSE`) |

They describe npm installs and their own Node scripts; in this studio, libraries come from `scripts/fetch.sh` and
screenshots from `post preview`. GSAP itself is used under GreenSock's standard no-charge licence
(https://gsap.com/standard-license), three.js and Lenis under MIT.

`scripts/fetch.sh` also puts these into a site on request (downloaded per site, never part of this pack), each listed
in the site's `assets/vendor/VERSIONS.txt`: pmndrs postprocessing (Zlib), troika-three-text with its helpers (MIT),
OGL (Unlicense), Theatre.js core (Apache-2.0; the Theatre.js studio is AGPL and is never shipped), culori (MIT), and
Poly Haven HDRIs, textures and models (CC0), credited in the site's `assets/CREDITS.txt`.
