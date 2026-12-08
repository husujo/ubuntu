#!/usr/bin/env bash
# Static MOBI audit. Never opens the ebook in a reader; extraction only runs inside Bubblewrap.

set -uo pipefail
umask 077

clone="git clone git@github.com:kevinhendricks/KindleUnpack.git"

usage="Usage: mobi-audit.sh [--report REPORT.md] [--no-extract] FILE.mobi

  --report FILE.md   report path (default: FILE-audit.md)
  --no-extract       static checks only, skip KindleUnpack
  -h, --help         show this help

Environment:
  KINDLEUNPACK_DIR   path to the cloned KindleUnpack repo
                     $clone"

die() { printf '%s\n' "$1" >&2; exit "${2:-1}"; }

input="" report="" extract=1

while (($#)); do
  case "$1" in
    --report)
      (($# < 2)) && die "Missing argument for --report" 2
      report=$2
      shift ;;
    --no-extract) extract=0 ;;
    -h|--help) echo "$usage"; exit ;;
    -*) die "Unknown option: $1" 2 ;;
    *)
      [[ -n $input ]] && die "Only one input file is supported" 2
      input=$1 ;;
  esac
  shift
done

[[ -z $input ]] && die "$usage" 2

# Preflight
missing=()
required_commands=(file exiftool /usr/bin/python3 strings clamscan)

for cmd in "${required_commands[@]}"; do
  command -v "$cmd" &>/dev/null || missing+=("$cmd")
done

# bwrap can be installed but blocked by system policy, so actually start a sandbox
sandbox=(bwrap --die-with-parent --new-session --unshare-net --ro-bind /usr /usr --ro-bind-try /lib /lib --ro-bind-try /lib64 /lib64 --dev /dev --proc /proc)
"${sandbox[@]}" /usr/bin/true &>/dev/null || missing+=("bwrap (not installed, or can't start a sandbox: check user namespaces)")

if ((extract)); then
  ku=${KINDLEUNPACK_DIR:-}
  [[ -r $ku/lib/kindleunpack.py ]] || missing+=("KindleUnpack (set KINDLEUNPACK_DIR to the cloned repo, or use --no-extract): $clone")
fi

if ((${#missing[@]})); then
  echo "Missing or unusable dependencies:" >&2
  printf '  - %s\n' "${missing[@]}" >&2
  die "Install: sudo apt install file binutils clamav libimage-exiftool-perl bubblewrap python3" 127
fi

# Paths
[[ -f $input && -r $input ]] || die "Not a readable file: $input"
input=$(realpath -- "$input") || exit
report=$(realpath -m -- "${report:-${input%.mobi}-audit.md}") || exit
[[ $report -ef $input ]] && die "Report path must not overwrite the input file"
mkdir -p "$(dirname "$report")" || exit

# section TITLE CMD...: run CMD and append its output to the report, max 500 lines
# The output is untrusted: strip control chars, and indent it since it could close a ~~~~ fence
section() {
  printf '## %s\n\n' "$1"
  shift
  printf '    $ %s\n' "${*@Q}"
  "$@" 2>&1 | sed -n '1,500{s/[[:cntrl:]]/ /g; s/^/    /p}; 501s/.*/    [truncated]/p'
  printf '\nExit status: %s\n\n' "${PIPESTATUS[0]}"
} >> "$report"

sha=$(sha256sum < "$input") || exit
sha=${sha%% *}

cat > "$report" <<MD || exit
# MOBI audit

- SHA-256: $sha
- [VirusTotal lookup](https://www.virustotal.com/gui/file/$sha) (opening it discloses the hash, nothing is uploaded)

How to read this:
- A clean scan does not prove the file is safe. Text may be compressed, and ClamAV only knows its current signatures.
- ClamAV FOUND: don't open the file.
- Structure warnings: corrupt, nonstandard, or deliberately malformed.
- Scripts, event handlers, URLs: can be legit, check the context. Exit status 1 means no matches.
- Extraction failure: could be DRM, corruption, or an unsupported variant.

MD

section "File info" stat "$input"
section "File type" file -b "$input"
section "Metadata" exiftool -G1 -a -s "$input"
section "First 256 bytes" od -Ax -tx1z -N 256 "$input"

section "MOBI structure" /usr/bin/python3 -Iu - "$input" <<'PY'
import sys

data = open(sys.argv[1], "rb").read()
size = len(data)

def num(pos, n=4):
    return int.from_bytes(data[pos:pos + n], "big")

if size < 78:
    sys.exit("WARNING: shorter than the 78-byte Palm header")

count = num(76, 2)
table_end = 78 + count * 8
print("Name:", data[:32].split(b"\0")[0])
print("Type and creator:", data[60:68], "(expected b'BOOKMOBI')")
print("Records:", count)
if count == 0 or table_end > size:
    sys.exit("WARNING: record table is empty or extends past the end of the file")

offs = [num(78 + i * 8) for i in range(count)]
bad = [i for i, off in enumerate(offs) if not table_end <= off < size or (i and off <= offs[i - 1])]
if bad:
    print(f"WARNING: {len(bad)} records out of bounds or out of order: {bad[:30]}")

rec = offs[0]
rec_end = offs[1] if count > 1 else size
print("Compression:", num(rec, 2))
print("Text length:", num(rec + 4))
print("Text records:", num(rec + 8, 2))
print("Text record size:", num(rec + 10, 2))
if data[rec + 16:rec + 20] != b"MOBI":
    sys.exit("WARNING: no MOBI signature in the first record")

mobi_len = num(rec + 20)
exth = rec + 16 + mobi_len
print("MOBI header length:", mobi_len)
print("MOBI version:", num(rec + 36))
if mobi_len < 8 or exth > rec_end:
    print("WARNING: MOBI header length doesn't fit the first record")
print("EXTH flag:", bool(num(rec + 128) & 0x40))
if data[exth:exth + 4] == b"EXTH":
    print(f"EXTH block: {num(exth + 4)} bytes, {num(exth + 8)} records")
PY

# -o with context, since ebook html can be one giant line
sus=(grep -aEino '.{0,80}(<script|javascript:|<iframe|on(load|error|click|mouseover)[[:space:]]*=|https?://).{0,80}')

section "Strings" strings -a -n 6 "$input"
strings -a -n 6 "$input" | section "Suspicious strings" "${sus[@]}"

section "ClamAV version" clamscan --version
section "ClamAV updater" systemctl status clamav-freshclam
section "ClamAV scan" clamscan -v "$input"

if ((extract)); then
  work=$(mktemp -d /var/tmp/mobi-audit.XXXXXXXX) || exit
  trap 'rm -rf "$work"' EXIT

  mounts=(--tmpfs /tmp --ro-bind "$ku" /ku --ro-bind "$input" /book.mobi --bind "$work" /out)
  section "KindleUnpack extraction" "${sandbox[@]}" "${mounts[@]}" --chdir /ku /usr/bin/python3 -m lib.kindleunpack -d /book.mobi /out
  section "Extracted files" find "$work" -mindepth 1 -ls
  section "Extracted file types" find "$work" -type f -exec file {} +
  section "Extracted suspicious content" "${sus[@]}" -r "$work"
  section "Extracted ClamAV scan" clamscan -r -i "$work"
fi

echo "Report written to: $report"
