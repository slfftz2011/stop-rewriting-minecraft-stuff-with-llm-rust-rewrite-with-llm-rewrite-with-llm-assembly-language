# 纯净 GNU as + ld 直出，零第三方依赖，零 libc
AS   := as
LD   := ld
ASFLAGS := --64
LDFLAGS :=

TARGET := stop_rewriting
SRC    := src/main.s
OBJ    := build/main.o

.PHONY: all run clean

all: $(TARGET)

$(OBJ): $(SRC)
	mkdir -p build
	$(AS) $(ASFLAGS) -o $(OBJ) $(SRC)

$(TARGET): $(OBJ)
	$(LD) $(LDFLAGS) -o $(TARGET) $(OBJ)

run: $(TARGET)
	./$(TARGET)

clean:
	rm -rf build $(TARGET)
