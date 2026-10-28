#include <iostream>
#include <sys/ipc.h>
#include <sys/shm.h>
#include <sys/wait.h>
#include <unistd.h>
#include <cstring>
using namespace std;

int main() {
    // Step 1: Create shared memory
    int shmid = shmget(IPC_PRIVATE, 1024, IPC_CREAT | 0666);

    if (shmid == -1) {
        perror("shmget");
        return 1;
    }

    /**  Step 2: Attach shared memory
     * Where attaching a shared memory region to a process
     * This way the process can access it
     * 
     * 0 -> success 
     * -1 -> error
     * 
     * shmat -> attach to the shared memory
    */
    char* shared_message = (char*) shmat(shmid, nullptr, 0);

    if (shared_message == (char*) -1) {
        perror("shmat");
        return 1;
    }

    // Step 3: Create a child process
    pid_t pid = fork();
    //Failure checking
    if (pid == -1) {
        perror("fork");
        return 1;
    }

     // CHILD PROCESS
    if (pid == 0) {
        //what we want to send to the shared region
        const char* message = "Hello from the child!";

        //Here, we're taking character from 'message' to 'shared_message' 
        //one character at a time
        strcpy(shared_message, message);
        cout << "Child wrote: " << shared_message << "\n";

        //shmdt -> detach from shared memory
        shmdt(shared_message);
    }

    // PARENT PROCESS
    else {
        // Wait for child to finish writing
        wait(nullptr);  

       cout << "Parent received: " << shared_message << "\n";

        shmdt(shared_message);

        // Remove shared memory
        shmctl(shmid, IPC_RMID, nullptr);
    }

    return 0;
}