files = ARGV.empty? ? Dir.glob("rails-api-*.tsv").sort : ARGV.sort

data = files.map do |f|
  File.readlines(f, chomp: true).each_with_object({}) do |line, h|
    k, v = line.split("\t", 2)
    h[k] = v
  end
end

all_keys = data.flat_map(&:keys).uniq.sort

puts (["key"] + files.map { |f| File.basename(f, ".tsv") }).join("\t")

all_keys.each do |key|
  puts ([key] + data.map { |d| d.fetch(key, "") }).join("\t")
end
