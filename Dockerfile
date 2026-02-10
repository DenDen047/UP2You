# FROM nvidia/cuda:11.3.1-cudnn8-devel-ubuntu20.04
FROM nvidia/cuda:12.1.0-cudnn8-devel-ubuntu22.04

# install standard library
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Tokyo
ENV USER_NAME=user
RUN apt update \
  && apt install -y vim wget curl sudo cmake g++ gfortran pkg-config build-essential zip \
  ninja-build htop ffmpeg libhdf5-dev libopencv-dev  \
  && apt install -y git \
  && apt -y autoremove \
  && apt -y clean \
  && apt -y autoclean \
  && rm -rf /var/lib/apt/lists/*
RUN adduser --disabled-password --gecos '' $USER_NAME \
  && adduser $USER_NAME sudo \
  && echo '%sudo ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers

# install anaconda
USER $USER_NAME
WORKDIR /home/$USER_NAME
RUN sudo apt install -y libxrandr2 libxrandr2 libxss1 \
    		   libxcursor1 libxcomposite1 libasound2 libxi6 libxtst6
RUN sudo wget -P /opt https://repo.anaconda.com/archive/Anaconda3-2023.07-2-Linux-x86_64.sh \
  && sudo bash /opt/Anaconda3-2023.07-2-Linux-x86_64.sh -b -p /opt/anaconda3 \
  && sudo rm /opt/Anaconda3-2023.07-2-Linux-x86_64.sh \
  && sudo chown -R $USER_NAME:$USER_NAME /opt/anaconda3
ENV PATH=/opt/anaconda3/bin:$PATH
RUN conda init bash
RUN conda update -n base -c defaults conda -y

# # download
# RUN export PATH=$PATH:/opt/anaconda3/bin \
#   && sudo ln -s /opt/anaconda3/bin/conda /usr/bin/conda \
#   && sudo conda create -n monodepth2 python=3.6.6 anaconda \
#   && sudo conda install -y pytorch=0.4.1 torchvision=0.2.1 -c pytorch -n monodepth2 \
#   && sudo ln -s /opt/anaconda3/envs/monodepth2/bin/pip /usr/bin/pip \
#   && sudo pip install tensorboardX==1.4 \
#   && sudo conda install -y opencv=3.3.1 -n monodepth2
