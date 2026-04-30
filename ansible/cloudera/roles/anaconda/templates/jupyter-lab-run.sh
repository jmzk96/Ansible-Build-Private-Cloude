#! /bin/bash
# start jupyter lab in the configured
export PATH=$PATH:{{ anaconda_home }}/envs/{{ anaconda_env_name }}/bin
{{ anaconda_home }}/envs/{{ anaconda_env_name }}/bin/jupyter-lab -y --config='{{ anaconda_conf_dir }}/jupyter_notebook_config.py'