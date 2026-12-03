# Body of cattery-check-config, wrapped by pkgs.writeShellApplication.

usage() {
  cat >&2 <<'EOF'
usage: cattery-check-config <flake-dir> [--diff <baseline.json>]

Prints the drvPath of every nixosConfigurations, darwinConfigurations,
homeConfigurations and images output of <flake-dir> as sorted JSON on stdout.
The cattery-modules input is replaced by the checkout around the current
directory, and the flake.lock of <flake-dir> is never written.

  --diff <baseline.json>   list the outputs that differ from an earlier run on stderr

Failed outputs are recorded as "ERROR" and their messages go to stderr.
JOBS sets the number of parallel evaluations (default 4).
Exits with 1 when an output fails to evaluate.
EOF
  exit 2
}

flake=""
baseline=""
while (($# > 0)); do
  case $1 in
    --diff)
      (($# >= 2)) || usage
      baseline=$2
      shift 2
      ;;
    -*) usage ;;
    *)
      [[ -z $flake ]] || usage
      flake=$1
      shift
      ;;
  esac
done
[[ -n $flake ]] || usage
if [[ -n $baseline && ! -f $baseline ]]; then
  echo "cattery-check-config: baseline $baseline not found" >&2
  exit 2
fi

if ! root=$(git rev-parse --show-toplevel 2>/dev/null); then
  echo "cattery-check-config: run it inside a cattery-modules checkout" >&2
  exit 2
fi
jobs=${JOBS:-4}
# A bare directory name would be read as a flake registry entry.
if [[ -d $flake ]]; then
  flake=$(realpath "$flake")
fi
flags=(--no-write-lock-file --override-input cattery-modules "path:$root")

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if ! nix eval "${flags[@]}" --json "$flake#." --apply '
  f:
  let
    names = set: builtins.attrNames (builtins.getAttr set f);
    has = set: builtins.hasAttr set f;
    quote = s: "\"" + s + "\"";
    perHost =
      set: suffix:
      if has set then map (h: set + "." + quote h + "." + suffix) (names set) else [ ];
    images =
      if has "images" then
        builtins.concatMap (
          h: map (i: "images." + quote h + "." + quote i) (builtins.attrNames (builtins.getAttr h f.images))
        ) (names "images")
      else
        [ ];
  in
  perHost "nixosConfigurations" "config.system.build.toplevel"
  ++ perHost "darwinConfigurations" "system"
  ++ perHost "homeConfigurations" "activationPackage"
  ++ images
' >"$tmp/names.json" 2>"$tmp/names.err"; then
  cat "$tmp/names.err" >&2
  exit 1
fi
mapfile -t attrs < <(jq -r '.[]' "$tmp/names.json")
out="$tmp/out"
mkdir "$out"
echo "cattery-check-config: evaluating ${#attrs[@]} outputs of $flake with $jobs jobs" >&2

# Writes {"<attr without quotes>": "<drvPath>" or "ERROR"} to $out/<i>.json.
evalOne() {
  local i=$1 attr=$2 key drv
  key=${attr//\"/}
  if drv=$(nix eval "${flags[@]}" --raw "$flake#$attr.drvPath" 2>"$out/$i.err"); then
    jq -n --arg k "$key" --arg v "$drv" '{($k): $v}' >"$out/$i.json"
  else
    jq -n --arg k "$key" '{($k): "ERROR"}' >"$out/$i.json"
    {
      echo "== $key"
      grep -v '^warning:' "$out/$i.err" | tail -n 20 || true
    } >"$out/$i.log"
  fi
}

running=0
for i in "${!attrs[@]}"; do
  evalOne "$i" "${attrs[$i]}" &
  running=$((running + 1))
  if ((running >= jobs)); then
    wait -n
    running=$((running - 1))
  fi
done
wait

result="$tmp/result.json"
if ((${#attrs[@]} > 0)); then
  jq -S -s 'add' "$out"/*.json >"$result"
else
  echo '{}' >"$result"
fi
cat "$result"

errors=$(jq '[.[] | select(. == "ERROR")] | length' "$result")
if ((errors > 0)); then
  cat "$out"/*.log >&2
fi
echo "cattery-check-config: ${#attrs[@]} outputs, $errors errors" >&2

if [[ -n $baseline ]]; then
  jq -r -n --slurpfile old "$baseline" --slurpfile new "$result" '
    $old[0] as $o
    | $new[0] as $n
    | ($o + $n | keys[]) as $k
    | if ($o | has($k) | not) then "added    \($k)"
      elif ($n | has($k) | not) then "removed  \($k)"
      elif $o[$k] != $n[$k] then "changed  \($k)"
      else empty
      end
  ' >"$tmp/diff.txt"
  cat "$tmp/diff.txt" >&2
  echo "cattery-check-config: $(wc -l <"$tmp/diff.txt") outputs differ from $baseline" >&2
fi

((errors == 0))
