#!/bin/bash
set -e
cd /root && bash "$UPSTREAM_DIR/Question-17/LabSetUp.bash"
rm -f /root/tls.key /root/tls.crt
