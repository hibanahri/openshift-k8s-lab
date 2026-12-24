apiVersion: kubevirt.io/v1
kind: VirtualMachine
metadata:
  name: ${vm_name}
  namespace: ${namespace}
  labels:
    role: ${role}
spec:
  runStrategy: Always
  instancetype:
    kind: virtualmachineclusterinstancetype
    name: ${instancetype}
  preference:
    kind: virtualmachineclusterpreference
    name: rhel.9
  dataVolumeTemplates:
    - metadata:
        name: ${vm_name}-volume
      spec:
        sourceRef:
          kind: DataSource
          name: rhel9
          namespace: openshift-virtualization-os-images
        storage:
          storageClassName: gp3
          resources:
            requests:
              storage: ${disk_size}
  template:
    metadata:
      labels:
        kubevirt.io/vm: ${vm_name}
        role: ${role}
    spec:
      domain:
        devices:
          disks:
            - name: rootdisk
              disk:
                bus: virtio
            - name: cloudinitdisk
              disk:
                bus: virtio
          interfaces:
            - name: default
              masquerade: {}
      networks:
        - name: default
          pod: {}
      volumes:
        - name: rootdisk
          dataVolume:
            name: ${vm_name}-volume
        - name: cloudinitdisk
          cloudInitNoCloud:
            userData: |
              #cloud-config
              user: rhel
              ssh_authorized_keys:
                - "${ssh_public_key}"
