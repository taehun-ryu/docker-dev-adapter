# Docker Dev Adapter

> ⚠️ 개인 개발환경에 맞춰 만든 Docker adapter입니다. 구조나 스크립트는 참고할 수 있지만, 다른 환경에서 그대로 사용하는 것은 추천하지 않습니다.

외부 Docker image 위에 개인 개발환경을 얹고, host의 코드 repo를 컨테이너에 mount해서 작업합니다.

예시 기준:

```text
parent-dir/
├── corner2tag          # code repo
└── docker-dev-adapter  # docker adapter repo
```

```text
code repo            https://github.com/taehun-ryu/corner2tag
docker adapter repo  https://github.com/tarhun-ryu/docker-dev-adapter
```

## 0. 사용자가 수정하는 파일

```text
env.local/<project>.env      프로젝트별/기기별 설정
packages/apt.txt            apt 패키지
packages/ros.txt            ROS 패키지
envs/environment.yml         conda env
envs/requirements.txt        pip requirements
```

`env.local/<project>.env`에서 주로 수정하는 항목:

```bash
BASE_IMAGE=<BASE_IMAGE>
HOST_WORKSPACE_DIR=<HOST_CODE_DIR>
HOST_DATASETS_DIR=<HOST_DATASETS_DIR>
HOST_GITCONFIG_PATH=<HOST_GITCONFIG_PATH>
INSTALL_CERES=auto
INSTALL_PANGOLIN=auto
```

`env.local/<project>.env`에는 host 경로와 container 경로를 구분하는 주석이 함께 생성됩니다.

## 1. 프로젝트 등록

```bash
git clone https://github.com/taehun-ryu/corner2tag
git clone https://github.com/tarhun-ryu/docker-dev-adapter

cd docker-dev-adapter
./scripts/init_env.sh [BASE_IMAGE] ../corner2tag
```

예:

```bash
./scripts/init_env.sh ../corner2tag
./scripts/init_env.sh osrf/ros:humble-desktop ../corner2tag
```

`BASE_IMAGE`를 생략하면 `nvidia/cuda:12.4.1-cudnn-devel-ubuntu22.04`를 사용합니다.

결과:

```text
env.local/corner2tag.env
.env -> env.local/corner2tag.env
```

이미 `env.local/corner2tag.env`가 있으면 덮어쓰지 않습니다. 다시 만들 때만:

```bash
./scripts/init_env.sh [BASE_IMAGE] ../corner2tag --force
```

## 2. 빌드와 실행

최근 선택한 프로젝트:

```bash
make build
make up
```

프로젝트를 명시해서 실행:

```bash
make build ENV=corner2tag
make up ENV=corner2tag
make enter ENV=corner2tag
make down ENV=corner2tag
make probe ENV=corner2tag
```

컨테이너 안에서 코드 repo는 기본적으로 여기입니다.

```bash
cd ~/workspace
```

## 3. 여러 기기에서 같은 프로젝트 사용

다른 기기에서는 code repo와 docker adapter repo를 다시 clone/pull하고, env는 새로 만듭니다.

```bash
git clone https://github.com/taehun-ryu/corner2tag
git clone https://github.com/tarhun-ryu/docker-dev-adapter

cd docker-dev-adapter
./scripts/init_env.sh [BASE_IMAGE] ../corner2tag
make build
make up
```

Git으로 공유하지 않는 로컬 파일:

```text
.env
env.local/*.env
```

이 파일들은 사용자명, UID/GID, host 경로, Xauthority, gitconfig 경로처럼 기기마다 달라지는 값을 담습니다.

## 4. Mount 관계

```text
Host                                Container
----                                ---------
HOST_WORKSPACE_DIR                  CONTAINER_WORKSPACE_DIR
HOST_DATASETS_DIR                   CONTAINER_DATASETS_DIR
HOST_GITCONFIG_PATH                 /home/<user>/.gitconfig
/tmp/.X11-unix                      /tmp/.X11-unix
$XAUTHORITY 또는 $HOME/.Xauthority  /home/<user>/.Xauthority
```

예시에서:

```text
../corner2tag  ->  ~/workspace
```

## 5. 컨테이너 안에서 자주 쓰는 명령

```bash
do_conda ai3d
do_ros
do_cuda
codex --version
```

## 6. 패키지 추가 흐름

컨테이너 안에서 새 패키지를 테스트한 뒤, 재현이 필요하면 아래 파일에 반영합니다.

```text
apt 패키지    -> packages/apt.txt
ROS 패키지    -> packages/ros.txt
conda 패키지  -> envs/environment.yml
pip 패키지    -> envs/requirements.txt
```

그다음:

```bash
git add .
git commit -m "Update development environment"
git push
```

다른 기기에서는:

```bash
git pull
make down ENV=corner2tag
make build ENV=corner2tag
make up ENV=corner2tag
```

## 7. One-off docker run

Adapter image를 빌드하지 않고 바로 실행할 때:

```bash
./scripts/run_docker_adapted.sh -- <image> <container_name> bash
```
