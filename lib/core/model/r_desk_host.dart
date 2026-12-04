class RdeskHost {
  final String name;
  final String address;
  final int port;
  final int? transferPort;

  const RdeskHost(
    this.name,
    this.address,
    this.port, {
    this.transferPort,
  });
}
