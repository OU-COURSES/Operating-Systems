#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/shm.h> // what includes the ipcs commands, containing posix communication mechanisms 
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>

int main(int argc, char *argv[]){
    int segment_id; //identifier of shared memory segment
    unsigned short mode; //permission of the memory

    //Where the info is stored
    struct shmid_ds shmbuffer; 

    //Step 1: Create a new shared memory segment using shmget
    segment_id = shmget(IPC_PRIVATE, 1024, IPC_CREAT | 0666);


    /** Step 2: Checking whether retrieving info about a memory 
     * segment fails
     * 0 -> success 
     * -1 -> Error 
    */
    if(shmctl(segment_id, IPC_STAT, &shmbuffer) == -1){
        printf("Unable to access segment %d\n", segment_id);
    }

    //Step 3: Output information about the segment in the required format
    //Output: Segment ID, key, owner uid, size, number of attaches 
    //ID       KEY          MODE        OWNER       SIZE        ATTACHES

    printf("%-20s %-10s %-10s %-10s %-10s %-10s\n",
       "ID", "KEY", "MODE", "OWNER", "SIZE", "ATTACHES");
    
    printf("%-20d %-10d", segment_id, shmbuffer.shm_perm._key);

    //MODE:OWNER
    if(mode & 0400) printf("r"); else printf("-");
    if(mode & 0200) printf("w"); else printf("-");
    if(mode & 0100) printf("a"); else printf("-");
    
    //MODE:GROUP
    if(mode & 0040) printf("r"); else printf("-");
    if(mode & 0020) printf("w"); else printf("-");
    if(mode & 0010) printf("a"); else printf("-");

    //MODE: WORLD
    if(mode & 0004) printf("r"); else printf("-");
    if(mode & 0002) printf("w"); else printf("-");
    if(mode & 0001) printf("a"); else printf("-");

    printf("    %-10d %-10zu %-10hu\n", shmbuffer.shm_perm.uid, shmbuffer.shm_segsz, shmbuffer.shm_nattch);

    //STEP 4: Create a Process using fork
    pid_t pid = fork();

    //STEP 5: The child process sends a message to the parent via shared memory segment
    //The one created in step one
    //The parent should print the message it received from the child 
    

    /** Here I'm attaching shared memory, then checking for failure */
    char *shared_region = (char*)shmat(segment_id, NULL, 0);
    if(shared_region == (void*) -1){
        perror("shmat");
        exit(1);
    }

    //Checking for forking failure 
    if(pid < 0){
        printf("Error: Unable to create fork \n");
        exit(1);
    }

    //THE CHILD
    else if(pid == 0){
        //The message that'll go into the shared region
        const char* message = "Hello parent process!";
        //Copying the message to the shared region
        strcpy(shared_region, message);

        //Detaching the shared memory segment from the process's address space
        shmdt(shared_region);
    }

    else{
        //Making the parent process wait until the child finishes 
        wait(NULL);
        //Printing the info stored in the shared memory 
        printf("Parent Recieved Message from Child: %s\n", shared_region);

        /** Detachment and Deletion
         * shmdt -> detaches from the shared memory, but it still exist
         * shmctl -> deleting the shared memory space 
         * 
         * We're deleting it with this statement because the parent process is the 
         * last to use it
         */
        shmdt(shared_region);
        shmctl(segment_id, IPC_RMID, NULL);
       
    }
    
    return 0;
}