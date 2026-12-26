#!/bin/bash

set -e

src_dir='/usr/src/snd_hda_macbookpro-0.1'
module_name='snd-hda-codec-cs8409'
dkms_name='snd_hda_macbookpro/0.1'
var_dkms_dir='/var/lib/dkms/snd_hda_macbookpro'
cur_dir=$(cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd)

# specify uninstall with the -r or -u argument
while getopts :ruk: arg
do
    case "${arg}" in
        r) dkms_remove=true;;
        u) dkms_remove=true;;
        k) target_kernel=$OPTARG;;
        *) echo "Invalid option or missing argument" >&2; exit 1;;
    esac
done

if [[ $dkms_remove = true ]]; then

    # we need this to ensure the original kernel module is restored
    # before we remove the whole /var/lib/dkms/snd_hda_macbookpro directory tree below
    # (which we dont need to do if we do the dkms remove)
    dkms remove "$dkms_name" --all

    # we dont need this if we do the above - the whole dkms module tree is removed by the above command
    # (in addition to restoring the original module)
    #[[ -e $var_dkms_dir ]] && rm -rf $var_dkms_dir && echo "removed $var_dkms_dir"

    # we do need to remove the symbolic link created manually below
    if [[ -L $src_dir && $(readlink -f "$src_dir") == "$cur_dir" ]]; then
        rm "$src_dir"
        echo "removed $src_dir"
    fi

    exit 0
fi

pushd $cur_dir > /dev/null

# create the symbolic link for source dkms seems to require
if [[ -L $src_dir ]]; then
    if [[ $(readlink -f "$src_dir") != "$cur_dir" ]]; then
        echo "$src_dir points to a different source directory" >&2
        exit 1
    fi
elif [[ -e $src_dir ]]; then
    echo "$src_dir already exists and is not a symbolic link" >&2
    exit 1
else
    ln -s "$cur_dir" "$src_dir"
fi

# note that this will store the original base kernel module under  /var/lib/dkms
# and needs dkms remove to be called to restore that original module back to the base kernel modules
if [[ -n $target_kernel ]]; then
    dkms install -c dkms.conf --force -m "$dkms_name" -k "$target_kernel"
else
    dkms install -c dkms.conf --force -m "$dkms_name"
fi

popd > /dev/null
