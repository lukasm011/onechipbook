.PHONY: clean
BUILD_DIR := build/
ASM_SRCS := assembly1.s
ASM_OBJS := $(patsubst %.s, $(BUILD_DIR)%.o, $(ASM_SRCS))
PY_PATH := ~/venvs/cocotb-venv/bin/python3
DUT_PATH := /home/lukas/digital/onechipbook/sim/cpu/
HEX_PATH := /home/lukas/digital/onechipbook/sim/test_sw/build/test.hex
comma := ,
LOCAL_TEST_ELFS := $(BUILD_DIR)test.elf
OFFICIAL_HEX_PATH := $(BUILD_DIR)official_test.hex
RVT_ISA_DIR := ../../third_party/riscv-tests/isa/
RVT_32UI_ENV := ../../third_party/riscv-tests/env/p/
RVT_32UI_ASM := $(wildcard $(RVT_ISA_DIR)rv32ui/*.S)
RVT_32UI_OBJS := $(patsubst $(RVT_ISA_DIR)rv32ui/%.S, $(BUILD_DIR)%.o, $(RVT_32UI_ASM))
RVT_32UI_ELFS := $(patsubst $(RVT_ISA_DIR)rv32ui/%.S, $(BUILD_DIR)%.elf, $(RVT_32UI_ASM))
RVT_32UI_HEXS := $(filter-out $(BUILD_DIR)fence_i.hex, $(patsubst $(RVT_ISA_DIR)rv32ui/%.S, $(BUILD_DIR)%.hex, $(RVT_32UI_ASM)))

test_final: $(BUILD_DIR)test.hex $(BUILD_DIR)test.elf
	$(MAKE) -C $(DUT_PATH) clean
	$(MAKE) -C $(DUT_PATH)
	$(PY_PATH) test_scripts/test_script.py -hex="$(HEX_PATH)" -memsize=$(MEMSIZE) -startaddr=0x4000 -debug

official_test: $(RVT_32UI_HEXS)
	#$(MAKE) -C $(DUT_PATH) clean
	#$(MAKE) -C $(DUT_PATH)
	$(PY_PATH) test_scripts/test_script.py -hex="$(PWD)/build/$(TEST_NAME).hex" -memsize=$(MEMSIZE) -startaddr=0x4000 -elf=$(BUILD_DIR)$(TEST_NAME).elf -nostack -find_end -debug

$(BUILD_DIR)%.hex: $(BUILD_DIR)%.elf
	riscv64-unknown-elf-objcopy -O binary $< $(BUILD_DIR)$*.bin
	$(PY_PATH) firmwarehexer.py --input $(BUILD_DIR)$*.bin --output $@ --startaddr 0x4000

$(LOCAL_TEST_ELFS): $(BUILD_DIR)%.elf: $(ASM_OBJS)
	riscv64-unknown-elf-ld --no-relax -m elf32lriscv -T script.lds -o $@ $^

$(RVT_32UI_ELFS): $(BUILD_DIR)%.elf : $(BUILD_DIR)%.o
	riscv64-unknown-elf-ld --no-relax -m elf32lriscv -T script.lds -o $@ $^

$(RVT_32UI_OBJS): $(BUILD_DIR)%.o : $(RVT_ISA_DIR)rv32ui/%.S
	mkdir -p $(BUILD_DIR)
	riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -c -o $@ $< -I $(RVT_32UI_ENV) -I $(RVT_ISA_DIR)macros/scalar/

$(ASM_OBJS): $(BUILD_DIR)%.o : $(BUILD_DIR)%.s
	mkdir -p $(BUILD_DIR)
	riscv64-unknown-elf-as -march=rv32i -mabi=ilp32 -o $@ $<

clean:
	rm -rf $(addprefix $(BUILD_DIR)*, .hex .bin .elf .o)
