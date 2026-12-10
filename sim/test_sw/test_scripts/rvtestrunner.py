import argparse
import subprocess
import re


test_names = ["addi", "add", "andi", "and", "auipc", "beq", "bge", "bgeu", "blt", "bltu", "bne", "jalr",\
              "jal", "lb", "lbu", "lh", "lhu", "lui", "lw", "ori", "or", "sb", "sh", \
                "slli", "sll", "slti", "sltiu", "slt", "sltu", "srai", "sra", "srli", "srl", "sub", "sw", \
                    "xori", "xor"]

failed = 0

for i in range(len(test_names)):
    print(f"Tried with {test_names[i]}")
    res = subprocess.run(["make", "official_test", "MEMSIZE=51200", f"TEST_NAME={test_names[i]}"], capture_output=True).stdout.decode('ASCII')
    res = re.findall("Test ([a-z]+)!", res)
    if res[0] != 'passed':
        print(f"Test {test_names[i]} failed. error {res}")
        failed+=1
    else:
        print(f"Test {test_names[i]} passed")

print(f"Failure rate {failed*100/len(test_names)}%")