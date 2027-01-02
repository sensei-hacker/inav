#!/usr/bin/env ruby

# Convert a raw firmware .bin (objcopy output) to UF2 format for RP2350.
#
# Usage: elf2uf2.rb <input.bin> <output.uf2> [--base-addr 0x10000000] [--family-id 0xe48bff59]
#
# UF2 spec: https://github.com/microsoft/uf2

require 'optparse'

UF2_MAGIC_START0 = 0x0A324655 # "UF2\n"
UF2_MAGIC_START1 = 0x9E5D5157
UF2_MAGIC_END    = 0x0AB16F30
UF2_FLAG_FAMILY  = 0x00002000

RP2350_FAMILY_ID  = 0xe48bff59 # rp2350-arm-s
RP2350_FLASH_BASE = 0x10000000
PAYLOAD_SIZE      = 256
DATA_SIZE         = 476 # data area of a 512-byte block, zero padded after the payload

def bin_to_uf2(data, base_addr, family_id)
    num_blocks = (data.bytesize + PAYLOAD_SIZE - 1) / PAYLOAD_SIZE

    (0...num_blocks).map do |i|
        offset = i * PAYLOAD_SIZE
        header = [UF2_MAGIC_START0, UF2_MAGIC_START1, UF2_FLAG_FAMILY, base_addr + offset,
                  PAYLOAD_SIZE, i, num_blocks, family_id].pack('V8')
        chunk = data.byteslice(offset, PAYLOAD_SIZE)
        header + [chunk].pack("a#{DATA_SIZE}") + [UF2_MAGIC_END].pack('V')
    end.join
end

base_addr = RP2350_FLASH_BASE
family_id = RP2350_FAMILY_ID
parser = OptionParser.new do |opts|
    opts.banner = "Usage: #{File.basename($0)} <input.bin> <output.uf2> [options]"
    opts.on('--base-addr ADDR', 'Flash base address') { |v| base_addr = Integer(v) }
    opts.on('--family-id ID', 'UF2 family ID') { |v| family_id = Integer(v) }
end
parser.parse!
abort parser.help if ARGV.length != 2

input, output = ARGV
# binread / binwrite: text mode would translate line endings on Windows
data = File.binread(input)
uf2 = bin_to_uf2(data, base_addr, family_id)
File.binwrite(output, uf2)

puts "#{input}: #{data.bytesize} bytes -> #{output}: #{uf2.bytesize} bytes (#{uf2.bytesize / 512} UF2 blocks)"
