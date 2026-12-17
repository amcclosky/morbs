#!/usr/bin/env bash
# AWS credential_process helper for Amp orbs: trades the orb's Amp OIDC token
# for temporary credentials of $AMP_AWS_ROLE_ARN. See docs/aws-oidc.md.
set -euo pipefail

: "${AMP_AWS_ROLE_ARN:?Set AMP_AWS_ROLE_ARN to the role orbs assume}"
account="$(cut -d: -f5 <<<"$AMP_AWS_ROLE_ARN")"
audience="${AMP_AWS_AUDIENCE:-urn:amp:aws:$account}"
session="amp-${AMP_THREAD_ID:-orb}"

amp orb id-token --audience "$audience" --ttl-seconds 300 |
  curl -fsS https://sts.amazonaws.com/ \
    --data-urlencode Action=AssumeRoleWithWebIdentity \
    --data-urlencode Version=2011-06-15 \
    --data-urlencode "RoleArn=$AMP_AWS_ROLE_ARN" \
    --data-urlencode "RoleSessionName=${session:0:64}" \
    --data-urlencode "DurationSeconds=${AMP_AWS_SESSION_SECONDS:-3600}" \
    --data-urlencode WebIdentityToken@- |
  python3 -c '
import json, sys, xml.etree.ElementTree as ET
ns = {"s": "https://sts.amazonaws.com/doc/2011-06-15/"}
c = ET.parse(sys.stdin).find(".//s:Credentials", ns)
f = lambda k: c.find("s:" + k, ns).text
print(json.dumps({"Version": 1, "AccessKeyId": f("AccessKeyId"),
  "SecretAccessKey": f("SecretAccessKey"), "SessionToken": f("SessionToken"),
  "Expiration": f("Expiration")}))
'
