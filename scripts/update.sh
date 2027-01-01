#!/usr/bin/env bash
# Point the cask at the newest tagged release of Zanttux/text3. Changes nothing if it is current.
# Each .dmg is downloaded, and GitHub must confirm that the release workflow built it.
set -euo pipefail
cd "$(dirname "$0")/.."
cask=Casks/text3.rb repo=Zanttux/text3
have=$(sed -n 's/^  version "\(.*\)"$/\1/p' "${cask}")
new=$(gh api "repos/${repo}/releases?per_page=30" --jq '.[] | select(.draft | not) | .tag_name' |
  grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sed 's/^v//' | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
[[ -n "${new}" ]] || {
  echo "no release found" >&2; exit 1
}
newest=$(printf '%s\n%s\n' "${have}" "${new}" | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
if [[ "${new}" == "${have}" ]] || [[ "${newest}" == "${have}" ]]
then
  echo "current: ${have}"; exit 0
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Each step must pass: "set -e" does not hold inside a command substitution.
sum()
{
  local file="text3-${new}-macos-$1.dmg"
  gh release download "v${new}" -R "${repo}" -p "${file}" -D "${tmp}" >&2 &&
    gh attestation verify "${tmp}/${file}" -R "${repo}" --source-ref "refs/tags/v${new}" \
      --signer-workflow "${repo}/.github/workflows/package.yml" >&2 &&
    shasum -a 256 "${tmp}/${file}" | cut -d' ' -f1
}
arm=$(sum aarch64) || exit 1
intel=$(sum x86_64) || exit 1
[[ "${arm}" =~ ^[0-9a-f]{64}$ && "${intel}" =~ ^[0-9a-f]{64}$ ]] || {
  echo "bad checksum" >&2
  exit 1
}
sed -i.bak -e "s/^  version \".*\"/  version \"${new}\"/" -e "s/arm:   \"[0-9a-f]*\"/arm:   \"${arm}\"/" \
  -e "s/intel: \"[0-9a-f]*\"/intel: \"${intel}\"/" "${cask}"
rm "${cask}.bak"
grep -q "\"${new}\"" "${cask}" && grep -q "${arm}" "${cask}" && grep -q "${intel}" "${cask}"
echo "updated: ${have} -> ${new}"
