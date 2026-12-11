import subprocess
import re
import argparse
import os

CWD = str(os.path.abspath(os.path.dirname(__file__)))

TESTBENCH = CWD+"/../../cpu/obj_dir/Vcpu_tb"
CMD_FILE = CWD+"/../build/spike_cmds.txt"
WAVEFORM_FILE = CWD+"/../../cpu/obj_dir/waveform.fst"

# CL Arguments
parser = argparse.ArgumentParser()
parser.add_argument('-hex', action="store")
parser.add_argument('-nostack', action="store_true")
parser.add_argument('-elf', action="store", default="build/test.elf")
parser.add_argument('-debug', action="store_true")
parser.add_argument('-memsize', action="store", dest='memsize')
parser.add_argument('-startaddr', action="store", dest='startaddr', default="0x4000")
parser.add_argument('-find_end', action="store_true")
parser.add_argument('-toolchain', action="store", default="riscv64-unknown-elf-")
parser.add_argument('-so', action="store", dest="so", default="0") #size override
args=parser.parse_args()

ABI_TO_X = {
    "zero": 0, "ra": 1, "sp": 2, "gp": 3, "tp": 4,
    "t0": 5, "t1": 6, "t2": 7,
    "s0": 8, "s1": 9,
    "a0": 10, "a1": 11, "a2": 12, "a3": 13,
    "a4": 14, "a5": 15, "a6": 16, "a7": 17,
    "s2": 18, "s3": 19, "s4": 20, "s5": 21, "s6": 22,
    "s7": 23, "s8": 24, "s9": 25, "s10": 26, "s11": 27,
    "t3": 28, "t4": 29, "t5": 30, "t6": 31,
}

IGNORED_REGS = []

if(args.nostack):
	IGNORED_REGS.append(2)

#Find program size
program_size = int(args.so, 0)


if(not program_size):
	if(args.find_end):
		objdump = (subprocess.run([args.toolchain+"objdump", "-d", args.elf], capture_output=True)).stdout.decode('ASCII')
		objdump = re.findall(r"([0-9a-f]+):	00000063          	beqz	zero,.{4} <pass", objdump)
		if(args.debug):
			print(f"{objdump}")
		program_size = int(objdump[0], 16) - int(args.startaddr, 0)
	else:
		program_size = int(subprocess.run([args.toolchain+"size", args.elf], capture_output=True).stdout.decode('ASCII').split()[6])

#Write spike commands
with open(CMD_FILE, "w") as cmd:
	cmd.write(f"until pc 0 {hex(program_size+int(args.startaddr, 0))}\nreg 0\nquit\n")

if(args.debug):
	print(f"PROGSIZE: {program_size}")
	print(f"{args.elf}")

golden_model_proc = subprocess.run(["spike", "-d", "--isa=rv32i", "-l", "--log-commits", f"-m{int(args.startaddr, 0)}:{args.memsize if args.memsize else program_size}", f"--debug-cmd={CMD_FILE}", f"{args.elf}"], capture_output=True, timeout=25)

golden_model = dict((re.findall("([a-z0-9]+): (0x[0-9a-f]{8})", golden_model_proc.stderr.decode('ASCII'))))

#Convert register names to numbers
for r in golden_model:
	r = ABI_TO_X.get(r)

golden_model = {ABI_TO_X.get(r): golden_model.get(r) for r in golden_model}

if(args.debug):
	print(args.hex)
	print(f"progsize: {program_size}")
real_model_proc = subprocess.run([TESTBENCH, f"+PROGSIZE={program_size+int(args.startaddr, 0)}", f"+HEX_FILE={args.hex}", f"+WAVEFORM={WAVEFORM_FILE}"], capture_output=True, timeout=25)

real_model = dict((re.findall("([0-9]+): ([0-9a-f]{8})", real_model_proc.stdout.decode('ASCII'))))

real_model = {int(r): real_model.get(r) for r in real_model}

#Parse logs
real_model_log = re.findall("([0-9]+) : ([0-9a-f]{8})", real_model_proc.stdout.decode('ASCII'))
golden_model_log = re.findall("x([0-9a-f]{8}) .*? x([0-9]+) +0x([0-9a-f]{8})", golden_model_proc.stderr.decode('ASCII'))

if(args.debug):
	print(f"DEBUG REAL {real_model_log}\n")
	print(f"DEBUG GOLDEN {golden_model_log}\n")
	print(f"startaddr {args.startaddr}")

offset = 0
while(int(golden_model_log[offset][0], 16) != int(args.startaddr, 0)):
	if(args.debug):
		print(f"compared {int(golden_model_log[offset][0], 16)} with {int(args.startaddr, 0)}")
	offset+=1

#Compare outputs
test = True
for i in range(len(real_model_log)):
	if(golden_model_log[offset+i][2] != real_model_log[i][1]):
		print(f"==========================\nError at instruction {i}.\nShould be {golden_model_log[offset+i][2]} is {real_model_log[i][1]}.\nRegister {real_model_log[i][0]}\nInstruction at addr {golden_model_log[offset+i][0]}")
		test = False
	if(golden_model_log[offset+i][1] != real_model_log[i][0]):
		#Check allignment, test outputs need to be revised if wrong. Does not imply non-matching registers
		print(f"Registers do not lign up at {offset+i}.\nExpected {golden_model_log[offset+i]}.\nGot{real_model_log[i]}.")
print("==========================")

for i in range(1, 32):
	if((int(golden_model.get(i), 16) != int("0x"+str(real_model.get(i)), 16)) and i not in IGNORED_REGS):
		print(f"\033[0mTest failed! Register {i} is {real_model.get(i)}, should be {golden_model.get(i)}\033[0m")
		test = False
if(test):
	print("\033[92mTest passed!\033[0m")
else:
	print("\033[91mTest failed!\033[0m")