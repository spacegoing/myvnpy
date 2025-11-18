#!/usr/bin/env bash

python=$1
pypi_index=$2
shift 2


[[ -z $python ]] && python=python3
[[ -z $pypi_index ]] && pypi_index=https://pypi.vnpy.com

uv pip install --upgrade pip wheel --index $pypi_index

# Get and build ta-lib
function install-ta-lib()
{   
    # install numpy first
    uv pip install numpy==2.2.3 --index $pypi_index

    pushd /tmp
    wget https://pip.vnpy.com/colletion/ta-lib-0.6.4-src.tar.gz
    tar -xf ta-lib-0.6.4-src.tar.gz
    cd ta-lib-0.6.4
    ./configure --prefix=/usr/local
    make -j1
    make install
    popd

    uv pip install numpy==2.2.3 ta-lib==0.6.4 --index $pypi_index
}
function ta-lib-exists()
{
    $prefix/ta-lib-config --libs > /dev/null
}
ta-lib-exists || install-ta-lib

apt-get update && apt-get install -y libegl1 libxcb-cursor0 \
                          libxkbcommon-x11-0 \
                          libxcb-icccm4 \
                          libxcb-image0 \
                          libxcb-keysyms1 \
                          libxcb-render-util0 \
                          locales

# Install local Chinese language environment
locale-gen zh_CN.GB18030

# GUI Settings Set default locale to Chinese (UTF-8)
apt-get install -y fonts-wqy-zenhei
locale-gen zh_CN.UTF-8
export LANG=zh_CN.UTF-8
export LANGUAGE=zh_CN.UTF-8
export LC_ALL=zh_CN.UTF-8

# Install VeighNa
uv pip install . --index $pypi_index

export TZ=Asia/Shanghai

uv pip install vnpy_sqlite vnpy_ctp vnpy_ctastrategy vnpy_ctabacktester vnpy_datamanager --index $pypi_index
