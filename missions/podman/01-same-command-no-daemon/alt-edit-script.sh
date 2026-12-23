#!/bin/bash
sed -i "s/^docker /podman /" /work/start.sh && bash /work/start.sh
