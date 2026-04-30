#!/bin/bash

#
# Script to generate config files, used to setup big data training clusters
# TODO: 
# Only works for single node setups (basis, nosql, spark and ml) and 
# not for multinode setups (administration, administration_stage3)
# 
#
# Input is taken from a file setup.conf
# Script creates a config file based on cluster.conf.sample for each ip address, listed in setup.conf
# Within the config file, the essential parameters are replaced

# get directory of this script
config_dir="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

local_conf=${config_dir}/setup.conf
cluster_conf_template=${config_dir}/cluster.conf.sample
source ${local_conf}

# TODO: add multinode config
setup="singlenode"

# Set field deperator to comma
orig_ifs=${IFS}
IFS=:

# loop over all ips
for ip in ${ips}
do
    host=${ip//./-}
    fqdn=${host}.exampleuser.test
    cluster_conf=${config_dir}/${conf_prefix}-${host}.conf

    cp ${cluster_conf_template} ${cluster_conf}

    # set machine1 IP and fqdn
    sed -i "s/\(^machine1=\)\(.*\)/\1${ip}/" ${cluster_conf}
    sed -i "s/\(^machine1_fqdn=\)\(.*\)/\1${fqdn}/" ${cluster_conf}

    # delete machine2 .. machine5 setting
    sed -i '/^machine2/d' ${cluster_conf}
    sed -i '/^machine3/d' ${cluster_conf}
    sed -i '/^machine4/d' ${cluster_conf}
    sed -i '/^machine5/d' ${cluster_conf}

    # set setup (singlenode / multinode)
    sed -i "s/\(^setup=\)\(.*\)/\1${setup}/" ${cluster_conf}
    
    # set local
    sed -i "s/\(^local=\)\(.*\)/\1${local}/" ${cluster_conf}

done

IFS=${orig_ifs}
