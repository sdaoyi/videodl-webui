# ── 构建阶段：编译依赖；build-essential / git 只存在于本阶段，不进入最终镜像 ──
FROM python:3.11-slim AS builder

ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        git \
        python3-dev \
    && rm -rf /var/lib/apt/lists/*

RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# videodl 未发布到 PyPI，只能从 git 安装；其余依赖与 requirements.txt 保持一致
RUN pip install fastapi "uvicorn[standard]" \
    && pip install "git+https://github.com/CharlesPikachu/videodl.git"

# ── 运行阶段：只拷贝 venv 与项目文件，无编译器、无 git ──
FROM python:3.11-slim AS runtime

# videodl 通过 PATH 调用 ffmpeg 合并 m3u8 / ts 等流，运行期必须存在
RUN apt-get update && apt-get install -y --no-install-recommends ffmpeg \
    && rm -rf /var/lib/apt/lists/*

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    VIDEODL_OUTPUT=/app/videodl_outputs \
    PATH="/opt/venv/bin:$PATH"

COPY --from=builder /opt/venv /opt/venv

WORKDIR /app

# .dockerignore 排除了 .git / 日志 / 下载目录等无关文件
COPY . .

RUN mkdir -p /app/videodl_outputs /app/logs

EXPOSE 9999

CMD ["python", "server.py"]
