# LogHawk Makefile
# 使用方式：
#   make          编译项目
#   make clean    清理编译产物
#   make run      编译并运行（需要 /var/log/syslog 读权限）
#   make test     编译并用模拟日志测试（无需 root 权限）

CC      = gcc
CFLAGS  = -Wall -Wextra -g -I./include
SRCS    = src/main.c \
          src/collector.c \
          src/processor.c \
          src/outputer.c \
          src/ipc.c \
          src/utils.c \
          src/logger.c \
          src/token_bucket.c
TARGET  = loghawk

.PHONY: all clean run test log

all: $(TARGET)

$(TARGET): $(SRCS)
	$(CC) $(CFLAGS) -o $@ $^
	@echo ""
	@echo "编译成功！"
	@echo ""
	@echo "运行方式："
	@echo "  sudo ./loghawk          # 读取真实 /var/log/syslog（需要 sudo）"
	@echo "  make test               # 用模拟日志测试（无需 sudo）"
	@echo ""

run: all
	sudo ./$(TARGET)

# 测试模式：生成模拟日志到 /tmp/test_syslog.log，然后启动 LogHawk 监控它
test: all
	@echo "=== 测试模式：模拟 syslog 日志 ==="
	@mkdir -p output_logs
	@touch /tmp/test_syslog.log
	@echo "启动 LogHawk（监控 /tmp/test_syslog.log）..."
	@./$(TARGET) &
	@sleep 2
	@echo "开始写入模拟日志..."
	@for i in 1 2 3 4 5 6 7 8 9 10; do \
		echo "Apr  1 10:00:0$$i hostname kernel: [INFO] 系统正常运行 count=$$i" >> /tmp/test_syslog.log; \
		sleep 0.5; \
		echo "Apr  1 10:00:0$$i hostname systemd[1]: [WARN] 服务响应慢 id=$$i" >> /tmp/test_syslog.log; \
		sleep 0.5; \
		echo "Apr  1 10:00:0$$i hostname mysql: [ERROR] Connection failed retry=$$i" >> /tmp/test_syslog.log; \
		sleep 0.5; \
	done
	@echo "模拟日志写入完成，等待处理..."
	@sleep 3
	@echo ""
	@echo "=== 处理结果 ==="
	@echo "--- INFO 日志 ---"
	@cat output_logs/info.log 2>/dev/null | tail -5 || echo "(空)"
	@echo "--- WARN 日志 ---"
	@cat output_logs/warn.log 2>/dev/null | tail -5 || echo "(空)"
	@echo "--- ERROR 日志 ---"
	@cat output_logs/error.log 2>/dev/null | tail -5 || echo "(空)"
	@echo ""
	@echo "停止 LogHawk..."
	@pkill -f ./$(TARGET) 2>/dev/null || true
	@sleep 1
	@echo "测试完成"

log:
	@tail -f output_logs/loghawk.log

clean:
	rm -f $(TARGET)
	rm -f /tmp/loghawk.offset /tmp/loghawk.pid /tmp/test_syslog.log
	@echo "清理完成"
