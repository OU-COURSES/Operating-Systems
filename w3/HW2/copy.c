#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>


#define MAX_LINE 80
void setup(char inputBuffer[], char *args[], int *background){
    int length;
    int start;
    int ct;

    ct = 0;

    length = read(STDIN_FILENO, inputBuffer, MAX_LINE);
    start = -1;
    if(length == 0) exit(0);
    
    if(length < 0){
        perror("Error reading the command");
        exit(-1);
    }

    for(int i=0; i < length; i++){
        switch(inputBuffer[i]){
            case ' ':
            case '\t':
                if(start != -1){
                    args[ct] = &inputBuffer[start];
                    ct++;
                }

                inputBuffer[i] = '\0';
                start=-1;
                break;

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
    int background;

    char *args[MAX_LINE/2 + 1];
    while(1){
        background = 0;
        printf("COMMAND->");
        fflush(stdout);
        setup(inputBuffer, args, &background);
    
    
//Forking Process
        pid_t pid = fork();

        if(pid == 0){
            execvp(args[0], args);
        }

        else if(pid > 0){
            if(background == 0){
                wait(NULL);
            }
        }

        else{
            printf("Process Creation failed");
        }
        
    }
}