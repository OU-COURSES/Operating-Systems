#include <iostream>
#include <sys/ipc.h>
#include <sys/shm.h>
using namespace std;

int main() {
    int segment_id = shmget(IPC_PRIVATE, 1024, IPC_CREAT | 0666);

    if (segment_id == -1) {
        perror("shmget failed");
        return 1;
    }

    struct shmid_ds shmbuffer;

    if (shmctl(segment_id, IPC_STAT, &shmbuffer) == -1) {
        perror("shmctl failed");
        return 1;
    }

    cout << "Segment ID: " << segment_id << "\n";
    cout << "Key: " << shmbuffer.shm_perm._key << "\n";
    cout << "Owner UID: " << shmbuffer.shm_perm.uid << "\n";
    cout << "Size: " << shmbuffer.shm_segsz << " bytes\n";
    cout << "Mode: " << shmbuffer.shm_perm.mode << "\n";
    cout << "Number of attaches: " << shmbuffer.shm_nattch << "\n";

    return 0;
}
