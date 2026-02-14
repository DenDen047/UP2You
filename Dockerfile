FROM nvidia/cuda:11.8.0-cudnn8-devel-ubuntu22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Tokyo
SHELL ["/bin/bash", "-lc"]

ARG USER_NAME=user
ARG CONDA_ENV_NAME=up2you
ARG PYTHON_VERSION=3.10
ARG PYTORCH3D_TARBALL_URL=https://anaconda.org/pytorch3d/pytorch3d/0.7.8/download/linux-64/pytorch3d-0.7.8-py310_cu118_pyt241.tar.bz2
ARG TORCH_CUDA_ARCH_LIST="8.6"

# ============================================================
# 1) Base OS packages
# ============================================================
RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    curl \
    ffmpeg \
    g++ \
    gfortran \
    git \
    htop \
    libasound2 \
    libffi-dev \
    libgl1 \
    libglib2.0-0 \
    libhdf5-dev \
    libopencv-dev \
    libxcomposite1 \
    libxcursor1 \
    libxi6 \
    libxrandr2 \
    libxss1 \
    libxtst6 \
    ninja-build \
    pkg-config \
    sudo \
    vim \
    wget \
    zip \
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash "${USER_NAME}" \
  && usermod -aG sudo "${USER_NAME}" \
  && echo '%sudo ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers

# ============================================================
# 2) Anaconda setup (reusable)
# ============================================================
ENV CONDA_DIR=/opt/anaconda3
RUN wget -q -P /tmp https://repo.anaconda.com/archive/Anaconda3-2023.07-2-Linux-x86_64.sh \
  && bash /tmp/Anaconda3-2023.07-2-Linux-x86_64.sh -b -p "${CONDA_DIR}" \
  && rm -f /tmp/Anaconda3-2023.07-2-Linux-x86_64.sh \
  && chown -R "${USER_NAME}:${USER_NAME}" "${CONDA_DIR}"

ENV PATH=${CONDA_DIR}/bin:$PATH
RUN conda update -n base -c defaults conda -y

USER ${USER_NAME}
WORKDIR /workspace/up2you

RUN conda create -n "${CONDA_ENV_NAME}" -c conda-forge "cpython=${PYTHON_VERSION}" -y
RUN echo "conda activate ${CONDA_ENV_NAME}" >> "/home/${USER_NAME}/.bashrc"

# ============================================================
# 3) Up2You dependencies
# ============================================================
COPY --chown=${USER_NAME}:${USER_NAME} requirements.txt ./requirements.txt

RUN conda run -n "${CONDA_ENV_NAME}" pip install \
    torch==2.4.1 \
    torchvision==0.19.1 \
    torchaudio==2.4.1 \
    --index-url https://download.pytorch.org/whl/cu118

RUN conda run -n "${CONDA_ENV_NAME}" pip install \
    kaolin==0.17.0 \
    -f https://nvidia-kaolin.s3.us-east-2.amazonaws.com/torch-2.4.1_cu118.html

RUN TORCH_CUDA_ARCH_LIST="${TORCH_CUDA_ARCH_LIST}" \
    conda run -n "${CONDA_ENV_NAME}" pip install --no-build-isolation \
    git+https://github.com/NVlabs/nvdiffrast.git

RUN conda run -n "${CONDA_ENV_NAME}" pip install \
    torch-scatter \
    -f https://data.pyg.org/whl/torch-2.4.1+cu118.html

RUN conda run -n "${CONDA_ENV_NAME}" pip install -r requirements.txt

# Workaround for pymeshlab/libffi compatibility issue.
RUN conda install -n "${CONDA_ENV_NAME}" -y -c conda-forge "libffi>=3.3"

# Install pytorch3d from official conda package archive.
RUN wget -q "${PYTORCH3D_TARBALL_URL}" -O /tmp/pytorch3d.tar.bz2 \
  && conda install -n "${CONDA_ENV_NAME}" -y /tmp/pytorch3d.tar.bz2 \
  && rm -f /tmp/pytorch3d.tar.bz2

COPY --chown=${USER_NAME}:${USER_NAME} . .

CMD ["/bin/bash"]
