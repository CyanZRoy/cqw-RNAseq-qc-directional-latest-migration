task hisat2 {
   File idx
   File Trim_R1
   File Trim_R2
   String idx_prefix
   String sample_id
   String docker
   String cluster
   String disk_size
   String pen_intronlen
   Int pen_cansplice
   Int pen_noncansplice
   Int min_intronlen
   Int max_intronlen
   Int maxins
   Int minins
   Int insert_size
   String sorted_bam = sample_id + ".sorted.bam"
   String sorted_bam_index = sample_id + ".sorted.bam.bai"
   String percent_bam = sample_id + ".percent.bam"
   String ins_size = sample_id + ".ins_size"
   String stats_file = sample_id + ".samtools.stats.txt"
   
   command <<<
		set -eo pipefail
		call_dir="$PWD"
		local_work=$(mktemp -d /tmp/hisat2.XXXXXXXX)
		finish_task() {
			cp -f "$call_dir/script" "$call_dir/script.txt" 2>/dev/null || true
			cp -f "$call_dir/stdout" "$call_dir/stdout.txt" 2>/dev/null || true
			cp -f "$call_dir/stderr" "$call_dir/stderr.txt" 2>/dev/null || true
			if [ "$1" -ne 0 ]; then
				cp -f "$local_work/${sample_id}.hisat2_summary.txt" "$call_dir/" 2>/dev/null || true
			fi
			rm -rf -- "$local_work" || true
		}
		trap 'finish_task "$?"' EXIT

		mkdir -p "$local_work/tmp"
		export TMPDIR="$local_work/tmp"
		export TMP="$TMPDIR"
		export TEMP="$TMPDIR"
		cd "$local_work"
		nt=$(awk '/^Cpus_allowed_list:/ {
			count = split($2, cpus, ",")
			for (i = 1; i <= count; i++) {
				if (split(cpus[i], bounds, "-") == 2) total += bounds[2] - bounds[1] + 1
				else total++
			}
			print total
		}' /proc/self/status)
		if [ "$nt" -gt 1 ]; then
			nt=$((nt - 1))
		fi
		hisat2 -t -p "$nt" \
			-x "${idx}/${idx_prefix}" \
			--pen-cansplice "${pen_cansplice}" \
			--pen-noncansplice "${pen_noncansplice}" \
			--pen-canintronlen "${pen_intronlen}" \
			--min-intronlen "${min_intronlen}" \
			--max-intronlen "${max_intronlen}" \
			--maxins "${maxins}" --minins "${minins}" \
			--rna-strandness RF \
			--un-conc-gz "${sample_id}_un.fq.gz" \
			-1 "${Trim_R1}" \
			-2 "${Trim_R2}" \
			2> "${sample_id}.hisat2_summary.txt" |
			samtools sort -m 1000000000 -T "$TMPDIR/sort" -o "${sorted_bam}" -

		cat "${sample_id}.hisat2_summary.txt" >&2
		samtools index "${sorted_bam}"
		samtools view -bs 42.1 "${sorted_bam}" > "${percent_bam}"
		samtools stats -i "${insert_size}" "${sorted_bam}" > "${stats_file}"
		awk '/^IS\t/ { sub(/^IS\t/, ""); print }' "${stats_file}" > "${ins_size}"
		cp -f \
			"${sorted_bam}" \
			"${sorted_bam_index}" \
			"${percent_bam}" \
			"${ins_size}" \
			"${stats_file}" \
			"${sample_id}_un.fq.1.gz" \
			"${sample_id}_un.fq.2.gz" \
			"${sample_id}.hisat2_summary.txt" \
			"$call_dir/"
   >>>
   
   runtime { 
		docker: docker 
		instanceTypes: [cluster]
		systemDisk: "cloud " + disk_size
		timeout: 864000
   }

   output {
      File out_bam = sorted_bam
      File out_bam_index = sorted_bam_index
      File out_percent = percent_bam
      File out_ins_size = ins_size
      File out_stats = stats_file
      File unmapread_1p = "${sample_id}_un.fq.1.gz"
      File unmapread_2p = "${sample_id}_un.fq.2.gz"
      File hisat2_summary = "${sample_id}.hisat2_summary.txt"
   }
}
