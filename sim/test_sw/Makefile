.PHONY: clean test_final official_test
include ../config.mk
TOOLCHAIN ?= riscv64-unknown-elf-
BUILD_DIR := build/
NON_OFFICIAL := non_official_tests/
ASM_SRCS := assembly1.s
ASM_OBJS := $(patsubst %.s, $(BUILD_DIR)%.o, $(ASM_SRCS))
PY ?= ~/venvs/cocotb-venv/bin/python3
DUT_PATH := ../cpu/
HEX_PATH := build/test.hex
LOCAL_TEST_ELFS := $(BUILD_DIR)test.elf
RVT_ISA_DIR := ../../third_party/riscv-tests/isa/
RVT_32UI_ENV := test_infra/
RVT_32UI_ASM := $(wildcard $(RVT_ISA_DIR)rv32ui/*.S)
RVT_32UI_OBJS := $(patsubst $(RVT_ISA_DIR)rv32ui/%.S, $(BUILD_DIR)%.o, $(RVT_32UI_ASM))
RVT_32UI_ELFS := $(patsubst $(RVT_ISA_DIR)rv32ui/%.S, $(BUILD_DIR)%.elf, $(RVT_32UI_ASM))
RVT_32UI_HEXS := $(filter-out $(BUILD_DIR)fence_i.hex, $(patsubst $(RVT_ISA_DIR)rv32ui/%.S, $(BUILD_DIR)%.hex, $(RVT_32UI_ASM)))

test_final: $(BUILD_DIR)test.hex $(BUILD_DIR)test.elf
	$(MAKE) -C $(DUT_PATH) clean
	$(MAKE) -C $(DUT_PATH)
	$(PY) test_scripts/test_script.py -hex="$(HEX_PATH)" -memsize=$(MEMSIZE) -startaddr=$(PROGSTART) -debug

official_test: $(RVT_32UI_HEXS)
	$(MAKE) -C $(DUT_PATH) clean
	$(MAKE) -C $(DUT_PATH)
	$(PY) test_scripts/test_script.py -hex="build/$(TEST_NAME).hex" -memsize=$(MEMSIZE) -startaddr=$(PROGSTART) -elf=$(BUILD_DIR)$(TEST_NAME).elf -nostack -find_end

$(BUILD_DIR)%.hex: $(BUILD_DIR)%.elf
	$(TOOLCHAIN)objcopy -O binary $< $(BUILD_DIR)$*.bin
	$(PY) firmwarehexer.py --input $(BUILD_DIR)$*.bin --output $@ --startaddr $(PROGSTART)

$(LOCAL_TEST_ELFS): $(BUILD_DIR)%.elf: $(ASM_OBJS)
	$(TOOLCHAIN)ld --no-relax -m elf32lriscv -T script.lds --defsym=PROGSTART=$(PROGSTART) -o $@ $^

$(RVT_32UI_ELFS): $(BUILD_DIR)%.elf : $(BUILD_DIR)%.o
	$(TOOLCHAIN)ld --no-relax -m elf32lriscv -T script.lds --defsym=PROGSTART=$(PROGSTART) -o $@ $^

$(RVT_32UI_OBJS): $(BUILD_DIR)%.o : $(RVT_ISA_DIR)rv32ui/%.S
	mkdir -p $(BUILD_DIR)
	$(TOOLCHAIN)gcc -march=rv32i -mabi=ilp32 -c -o $@ $< -I $(RVT_32UI_ENV) -I $(RVT_ISA_DIR)macros/scalar/

$(ASM_OBJS): $(BUILD_DIR)%.o : $(NON_OFFICIAL)%.s
	mkdir -p $(BUILD_DIR)
	$(TOOLCHAIN)as -march=rv32i -mabi=ilp32 -o $@ $<

print-%:
	@echo $* = $($*)

clean:
	rm -rf $(addprefix $(BUILD_DIR)*, .hex .bin .elf .o)
