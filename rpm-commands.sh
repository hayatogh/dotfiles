#!/bin/bash

rpmc()
{
	rpm -qp --changelog "$@"
}

rpmt()
{
	(($# == 1)) || return 1
	rpm2cpio "$1" | cpio -t --quiet
}

rpmi()
{
	(($# == 1 || $# == 2)) || return 1
	local rpm=$1 base=${1##*/} pat tar

	if [[ ${2:-} ]]; then
		pat=$2
	elif [[ $base =~ ^kernel ]]; then
		pat=linux
	else
		pat=$(grep -Eo '[a-z0-9]+(-[a-z]+)*' <<<$base | head -n1)
		[[ $pat ]] || return 1
	fi

	tar=$(rpmt "$rpm" | grep -Eo '^'"$pat"'([-0-9.]+(\.(el|fc)[0-9_]+)?.tar.(xz|bz2|gz))?$')
	[[ $tar ]] || return 1

	rpm2cpio "$rpm" | cpio -idu --quiet "$tar" || return $?
	echo $tar
}

rpmia()
{
	(($# == 1)) || return 1
	local rpm=$(realpath "$1") dir=$(basename "$1" .rpm)
	mkdir "$dir" || return 1
	cd "$dir"
	rpm2cpio "$rpm" | cpio -idu --quiet
	if [[ $? -ne 0 ]]; then
		cd -
		rmdir "$dir"
	fi
}

rpmsort()
{
	local f=${1:-} cand
	if [[ $f ]]; then
		if [[ -d $f ]]; then
			f=$f/sos_commands/rpm/package-data
		fi
	else
		for cand in {.,sos,sos*}/sos_commands/rpm/package-data; do
			if [[ -f $cand && -s $cand ]]; then
				f=$cand
				break
			fi
		done
	fi

	{
		if [[ $f ]]; then
			echo "Reading $f" >&2
			cat "$f"
		else
			echo 'Executing rpm -qa ..' >&2
			LC_ALL=C rpm --nodigest -qa --qf="%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\t%{INSTALLTIME:date}\t%{INSTALLTIME}\n"
		fi
	} | awk -F '\t' '{printf "%s\t%-59s\t%s\n", $3, $1, $2}' | sort -rnk1,1
}
