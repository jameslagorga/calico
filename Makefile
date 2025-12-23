IMAGE_NAME := gcr.io/binocular-cv/calico:latest
DOCKERFILE := Dockerfile

.PHONY: all build push

all: build push

build:
	docker build --platform linux/amd64 -t $(IMAGE_NAME) -f $(DOCKERFILE) .

push:
	docker push $(IMAGE_NAME)

apply:
	kubectl apply -f ../../kubernetes/calico-job.yaml

delete:
	kubectl delete -f ../../kubernetes/calico-job.yaml
