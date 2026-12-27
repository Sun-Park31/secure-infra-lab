# -*- mode: ruby -*-
# Blue Team Quest - 격리된 실습 랩
# 실행: vagrant up / 재구축: vagrant destroy -f && vagrant up

require "yaml"

settings_file = File.exist?(File.join(__dir__, "settings.yml")) ? "settings.yml" : "settings.example.yml"
S = YAML.load_file(File.join(__dir__, settings_file))

Vagrant.configure("2") do |config|
  # 호스트 폴더 자동 공유 비활성화 (공격 대상이 호스트 파일을 보지 못하게)
  config.vm.synced_folder ".", "/vagrant", disabled: true

  # ---------- 공격 대상 서버 (LAMP) ----------
  config.vm.define "target" do |t|
    t.vm.box      = "bento/ubuntu-24.04"
    t.vm.hostname = "target"
    t.vm.network "private_network", ip: S["target_ip"]

    t.vm.provider "virtualbox" do |vb|
      vb.name   = "btq-target"
      vb.memory = 2048
      vb.cpus   = 2
    end

    # 1) 웹앱 코드를 VM의 /tmp/webapp 로 복사 (vagrant 사용자 권한)
    t.vm.provision "file", source: "webapp", destination: "/tmp/webapp"

    # 2) root 스크립트가 LAMP 설치 + DB + 배포 (file 다음에 실행됨)
    t.vm.provision "shell",
      path: "provision/target.sh",
      env:  {
        "LAB_SUBNET"  => S["lab_subnet"],
        "DB_NAME"     => S["db_name"],
        "DB_USER"     => S["db_user"],
        "DB_PASSWORD" => S["db_password"],
        "VULN_MODE"   => S["vuln_mode"]
      }
  end

  # ---------- 공격용 VM ----------
  config.vm.define "kali" do |k|
    k.vm.box      = "kalilinux/rolling"
    k.vm.hostname = "kali"
    k.vm.network "private_network", ip: S["kali_ip"]

    k.vm.provider "virtualbox" do |vb|
      vb.name   = "btq-kali"
      vb.memory = 4096
      vb.cpus   = 2
      vb.gui    = true
    end

    # 자동 공격 스크립트를 Kali로 복사
    k.vm.provision "file", source: "attacks", destination: "/home/vagrant/attacks"

    k.vm.provision "shell",
      path: "provision/kali.sh",
      env:  { "KALI_IP" => S["kali_ip"], "LAB_PREFIX" => S["lab_subnet"].split("/").last }
  end

  # ---------- 로그 수집 서버 (5주차 추가 예정) ----------
  # config.vm.define "siem" do |s|
  #   s.vm.box = "bento/ubuntu-24.04"
  #   s.vm.network "private_network", ip: S["siem_ip"]
  #   s.vm.provider "virtualbox" do |vb|
  #     vb.memory = 4096
  #     vb.cpus   = 2
  #   end
  # end
end
