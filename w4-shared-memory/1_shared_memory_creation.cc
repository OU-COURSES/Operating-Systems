#include <iostream>
#include <iomanip>
#include <sys/ipc.h>
#include <sys/shm.h>
#include <cstdlib>
using namespace std;

/** METHOD EXPLANATION
 * Here we're creating a region in memory where any process can access
 * 
 * 1. The OS creates the region 
 * 2. Processes must attach to it before accessing it 
 */

int main(){
    /**
     * IPC_PRIVATE -> requests a new unique segment
     * 1024 -> Allocates 1024 bytes 
     * IPC_CREAT -> creates a new segment
     * 0666 -> read/write permission
     */
    int shmid = shmget(IPC_PRIVATE, 1024, IPC_CREAT | 0666);

    /**If shmget() is successful it return 0, else -1 */
    if(shmid == -1){
        perror("shmget failed");
        return 1;
    }

    cout << "Shared memory created successfully! \n";
    cout << "Shared Memory ID: " << shmid << endl;


    return 0;
}