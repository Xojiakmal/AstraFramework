# Avval: raven build main.rv -o main
FROM archlinux:base
RUN pacman -Sy --noconfirm postgresql-libs
WORKDIR /app
COPY main ./
COPY templates templates
CMD ["./main"]
