# Tutorial trên iximiuz Labs

`tutorials/cka-prep-2025-v2/index.md` là tutorial chạy trên playground `k8s-omni`
(`cplane-01`, `node-01`, `node-02`, `dev-machine`).

Trang tutorial có nguyên văn đề (dùng với sự đồng ý của tác giả markdjones82/CKA-PREP-2025-v2) và link video. Đề cũng in được bằng `cka question N`.

## Đăng lần đầu

```bash
curl -sf https://labs.iximiuz.com/cli/install.sh | sh
export PATH=$PATH:$HOME/.iximiuz/labctl/bin
labctl auth login

git clone https://github.com/anhphan96/CKA-PREP-2025-v2-iximiuz.git ~/CKA-PREP-2025-v2-iximiuz
cd ~/CKA-PREP-2025-v2-iximiuz/iximiuz/tutorials/cka-prep-2025-v2
labctl content create tutorial cka-prep-2025-v2-k8s-1-37      # in ra tên có hậu tố, ví dụ cka-prep-2025-v2-k8s-1-37-xxxxxxxx
labctl content push tutorial <tên-vừa-in> --dir . --file index.md --force
```

## Cập nhật

```bash
cd ~/CKA-PREP-2025-v2-iximiuz && git pull
cd iximiuz/tutorials/cka-prep-2025-v2
labctl content push tutorial <tên> --dir . --file index.md --force
```
