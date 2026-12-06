#!/bin/bash

# pack_for_host.sh

# 获取当前脚本所在的绝对路径
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 导入工具脚本
# 直接在同级目录下找 tool_scripts
source "$SCRIPT_DIR/tool_scripts/title.sh"
source "$SCRIPT_DIR/tool_scripts/base_dir.sh"
source "$SCRIPT_DIR/tool_scripts/timer.sh"

timer.start "本地打包计时"

# 注意修改 oh-my-env 目录名为你的目录名
dir=oh-my-env-2
# 日期时间格式作为版本号
time=$(date +'%Y%m%d-%H%M%S')
# 压缩包文件名称
dist=tmp/mangosteen-$time.tar.gz
current_dir=$(dirname $0)
deploy_dir=$BASE_DIR/$dir/mangosteen_deploy
gemfile=$current_dir/../Gemfile
gemfile_lock=$current_dir/../Gemfile.lock
vendor_dir=$current_dir/../vendor
vendor_1=rspec_api_documentation

yes | rm tmp/mangosteen-*.tar.gz;
yes | rm $deploy_dir/mangosteen-*.tar.gz;

title '打包源代码'
# 打包排除目录
tar --exclude="tmp/cache/*" --exclude="tmp/deploy_cache/*" --exclude="vendor/*" -cz -f $dist *
echo "源代码已打包为 $dist"
###
title "打包本地依赖 ${vendor_1}"
bundle cache --quiet
tar -cz -f "$vendor_dir/cache.tar.gz" -C ./vendor cache
tar -cz -f "$vendor_dir/$vendor_1.tar.gz" -C ./vendor $vendor_1
echo "本地依赖已打包为 $vendor_dir/cache.tar.gz 和 $vendor_dir/$vendor_1.tar.gz"
###
title '创建远程目录'
echo "已创建远程目录 $deploy_dir"
mkdir -p $deploy_dir/vendor
###
title '上传源代码和依赖'
cp $dist $deploy_dir/
yes | rm $dist
cp $gemfile $deploy_dir/
cp $gemfile_lock $deploy_dir/
cp $vendor_dir/cache.tar.gz $deploy_dir/vendor/
yes | rm $vendor_dir/cache.tar.gz
cp $vendor_dir/$vendor_1.tar.gz $deploy_dir/vendor/
yes | rm $vendor_dir/$vendor_1.tar.gz
echo "源代码和依赖已上传至 $deploy_dir"
echo "包含文件 $gemfile, $gemfile_lock, $vendor_dir/cache.tar.gz, $vendor_dir/$vendor_1.tar.gz"
###
title '上传 Dockerfile'
cp $current_dir/../config/host.Dockerfile $deploy_dir/Dockerfile
echo "Dockerfile 已上传至 $deploy_dir"
###
title '上传 setup 脚本'
cp -r $current_dir/tool_scripts $deploy_dir/
cp $current_dir/setup_host.sh $deploy_dir/
echo "setup_host.sh 已上传至 $deploy_dir"
###
title '上传版本号'
echo $time > $deploy_dir/version
echo "版本文件 version 已上传至 $deploy_dir/version"
###
echo '宿主机上传完成，下一步请在宿主机上执行 mangosteen_deploy/setup_host.sh 脚本以完成部署。'
###
timer.end "本地打包计时"
###
