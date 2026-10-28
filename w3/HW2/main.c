#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>


#define MAX_LINE 80
void setup(char inputBuffer[], char *args[], int *background){
    //Number of characters in the command line
    int length;
    //location of the next command parameter inputBuffer
    int start;
    //index of the next command into args
    int ct;

    ct = 0;
    /** Read bytes from the keyboard into a buffer
     * STDIN_F.. - standard input
     * inputBuffer - where the data is stored
     * MAX_LINE - max number of bytes allowed to be read
     * length - How many were actually read
     */
    length = read(STDIN_FILENO, inputBuffer, MAX_LINE);
    start = -1;
    if(length == 0) exit(0);
    
    if(length < 0){
        perror("Error reading the command");
        exit(-1);
    }

    /** Focuses on structuring the command by 
     * putting each in the a list in their own index
     * 
     * 
     */
    for(int i=0; i < length; i++){
        switch(inputBuffer[i]){
            //For space and tab, we seperate command and its parameter 
            case ' ':
            case '\t':
                if(start != -1){
                    args[ct] = &inputBuffer[start];
                    ct++;
                }

                inputBuffer[i] = '\0';
                start=-1;
                break;

            //Newline are ignored, and labelled as null in the args list
            case '\n':
                if(start != -1){
                    args[ct] = &inputBuffer[start];
                    ct++;
                }
                inputBuffer[i] = '\0';
                args[ct] = NULL;
                break;
            
            case '&':
                *background = 1;
                inputBuffer[i] = '\0';
                break;
            
            default:
                if(start == -1) start = i;
        }
    }

    args[ct] = NULL;
}


int main(void){
    char inputBuffer[MAX_LINE];
    //Equal 1 if command is followed by '&'
    int background;

    char *args[MAX_LINE/2 + 1];
    while(1){
        background = 0;
        printf("COMMAND->");
        fflush(stdout);
        setup(inputBuffer, args, &background);
    
    
//Forking Process
        pid_t pid = fork();
        //If the pid==0, then it's a child process
        //So it has to execute the commands and its parameter
        if(pid == 0){
            execvp(args[0], args);
        }

        /** & operator means to run something in the background
         * So the parent shell doesn't need to wait for it 
         * 
         * The only indicator that there's something that needs to run 
         * in the background, is if background==1 or background!=0
         */
        else if(pid > 0){
            if(background == 0){
                wait(NULL);
            }
        }

        //There's only two types of process parent (pid > 0) or child (pid == 0 )
        //If neither something went wrong
        else{
            printf("Process Creation failed");
        }
        
    }
}

