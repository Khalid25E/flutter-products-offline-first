enum SyncStatus {
  synced,
  pendingCreate,
  pendingUpdate,
  pendingDelete;

  static SyncStatus fromName(String? value) {
    for (final status in SyncStatus.values) {
      if (status.name == value) {
        return status;
      }
    }
    return SyncStatus.synced;
  }
}
