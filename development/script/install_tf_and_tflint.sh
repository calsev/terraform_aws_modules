#!/usr/bin/env bash
set -ex

sys='linux'
arch=$(dpkg-architecture -q DEB_BUILD_ARCH)
tf_ver=$(cat ver_tf)
tflint_ver=$(cat ver_tflint)
bucket=cdn-bucket.calsev.com
plugin_dir="${TFLINT_PLUGIN_DIR:-${HOME}/.tflint.d/plugins}"
plugins=$(.venv/bin/python script/tflint_plugins.py)

if [ -x "$(command -v terraform)" ] && [[ "$(terraform --version)" =~ $tf_ver ]]; then
  echo Terraform installed, skipping
else
  aws s3 cp --no-progress "s3://$bucket/installer/terraform_${sys}_${arch}_${tf_ver}" terraform
  chmod 755 terraform
  sudo chown root:root terraform
  sudo mv -f terraform /usr/local/bin/terraform
fi

if tflint_output=$(tflint --version 2>/dev/null) &&
    [[ ${tflint_output%%$'\n'*} == "TFLint version $tflint_ver" ]]; then
  echo TFLint installed, skipping
else
  aws s3 cp --no-progress "s3://$bucket/installer/tflint_${sys}_${arch}_${tflint_ver}" tflint
  chmod 755 tflint
  sudo chown root:root tflint
  sudo mv -f tflint /usr/local/bin/tflint
fi

terraform --version
tflint --version

while read -r name source version; do
  plugin_bin="$plugin_dir/$source/$version/tflint-ruleset-$name"
  if [ -f "$plugin_bin" ]; then
    echo "tflint-ruleset-$name installed, skipping"
  else
    aws s3 cp --no-progress \
      "s3://$bucket/installer/tflint_ruleset_${name}_${sys}_${arch}_${version}" \
      "$plugin_bin"
    chmod 755 "$plugin_bin"
  fi
done <<< "$plugins"
