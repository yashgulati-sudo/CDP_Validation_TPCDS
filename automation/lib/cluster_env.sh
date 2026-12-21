#!/bin/bash
# Shared cluster settings for the TPC-DS kits.

tpcds_source_config() {
  local script_dir=$1
  local root config
  root="$(cd "$script_dir/.." && pwd)"
  config="${TPCDS_CONFIG:-$root/automation/cluster.env}"
  if [[ ! -f "$config" ]]; then
    echo "Missing cluster config: $config" >&2
    return 1
  fi
  set -a
  # shellcheck disable=SC1090
  source "$config"
  set +a
}

hive_jdbc_url() {
  local database=$1
  local trust="ssl=true;trustStoreType=jks;sslTrustStore=${TRUSTSTORE};trustStorePassword=${TRUSTSTORE_PASS}"
  if [[ "${CLUSTER_PROFILE}" == "vw" ]]; then
    printf 'jdbc:hive2://%s:443/%s;transportMode=http;httpPath=cliservice;socketTimeout=60;%s;retries=3;kerberosEnableCanonicalHostnameCheck=false;principal=%s@%s' \
      "$HIVE_VW_HOST" "$database" "$trust" "$HIVE_VW_PRINCIPAL" "$REALM"
  else
    printf 'jdbc:hive2://%s/%s;serviceDiscoveryMode=zooKeeper;zooKeeperNamespace=hiveserver2;principal=hive/_HOST@%s;%s' \
      "$ZK_HOSTS" "$database" "$REALM" "$trust"
  fi
}

# tpcds-gen.sh and tpcds-setup.sh execute this string with a second round of shell parsing.
hive_beeline_prefix() {
  printf 'beeline -u "%s"' "$(hive_jdbc_url "${1:-default}")"
}

impala_shell_array() {
  if [[ "${CLUSTER_PROFILE}" == "vw" ]]; then
    IMPALA_SHELL=(impala-shell --protocol=hs2-http --ssl -i "${IMPALA_COORD}:${IMPALA_PORT_VW:-443}" -s hive -k --kerberos_host_fqdn="dwx-env-${ECS_ENV}.cdp.local")
  else
    IMPALA_SHELL=(impala-shell -V -k --ssl -i "${IMPALA_HOST}:${IMPALA_PORT:-21050}")
  fi
}
