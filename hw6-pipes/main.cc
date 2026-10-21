#include <iostream>
#include <sys/wait.h>
#include <unistd.h>
#include <vector>
#include <cstdlib>
#include <cstring>
#include <random>
using namespace std;

int main()
{
    int num_voters, num_rounds;
    cout << "Enter the number of voters: ";
    cin >> num_voters;
    if(cin.fail() || num_voters <= 0){
        cout << "ERROR: The number of voters must be a positve integers\n";
        return 1;
    }

    cout << "Enter the number of rounds: ";
    cin >> num_rounds;
    if(cin.fail() || num_rounds <= 0){
        cout << "ERROR: The number of rounds must be a positve integers\n";
        return 1;
    }

//--------------  Parent creating N pipes --------------

    /** Stores each voters file descriptor (basically like permissions)
     * [0] -> read
     * [1] -> write
     *      voter 0 -> {read0, write0}
     *      voter 1 -> {read1, write1} ....
     *
     * basically 'int file_descriptors[num_voter][2]'
     */

    vector<vector<int>> file_descriptors(num_voters, vector<int>(2));

    //Creating a pipe for each voter
    for (int i = 0; i < num_voters; i++){
        // data() -> points to the actual "array" portion stored inside the vector (kept causing errors not being able to recognize int)
        int pipe_result = pipe(file_descriptors.at(i).data());

        //error checking
        if (pipe_result == -1){
            cout << "ERROR: Failed to create pipe: " << i << endl;
            exit(1);
        }
    }

//--------------  CHILDREN PROCESSES CREATION --------------
    int voter_id = -1;
    vector<pid_t> pid_list(num_voters);

    for (int i = 0; i < num_voters; i++){
        pid_list[i] = fork();

        //error checking
        if (pid_list[i] < 0){
            cout << "ERROR: Failed to create child: " << i << endl;
            exit (-1);
        }

        // if it's a child process, stop so they don't create their own children
        if (pid_list[i] == 0){
            voter_id = i;
            break;
        }
            
    }


    
//-------------- CHILDREN VOTING --------------

    //If you're not parent (parent never changes the voter_id variable)
    if(voter_id != -1){

        for(int voter = 0; voter < num_voters; voter++){
            //closing reading operations since it's not needed
            close(file_descriptors[voter][0]);

            // If the this pipe doesn't belong to the current child close the writing end as well
            if(voter != voter_id) close(file_descriptors[voter][1]);
        }

       //Create the random generator and then creates a coin flip for extra randomness 
        mt19937 gen(random_device{}());
        bernoulli_distribution coin(0.5);

        for(int round = 0; round < num_rounds; round++){
            const int MSG_SIZE = 4;
            char message[MSG_SIZE] = {0};

            //coin(gen) return true or false 
            if(!coin(gen)) strcpy(message, "NO"); 

            else strcpy(message, "YES"); 

            write(file_descriptors[voter_id][1], message, MSG_SIZE);
        }

        //The children have voted so there's nothing else for them to do
        //Close the writing operation and return
        close(file_descriptors[voter_id][1]);
        return 0;
    }



//-------------- PARENT COLLECTING --------------

    //Closing writing operations for every voter pipe 
    for(int voter = 0; voter < num_voters; voter++) 
        close(file_descriptors[voter][1]);


    for(int round = 0; round < num_rounds; round++){
        int yes_voters = 0;
        int no_voters = 0;

        cout << "\n\n------ Round " << round + 1 << " ------\n";

        for(int voter = 0; voter < num_voters; voter++){
            const int MSG_SIZE = 4;
            char buffer[MSG_SIZE] = {0};


            ssize_t bytes_read = read(file_descriptors[voter][0], buffer, MSG_SIZE);
            if (bytes_read != MSG_SIZE) { 
                cout << "ERROR: bad read from voter " << voter+1 << endl; 
                exit(1); 
            }

            if(strcmp(buffer, "YES") == 0) yes_voters++;

            else if(strcmp(buffer, "NO") == 0) no_voters++;

            cout << "Voter: " << voter+1 << " votes: " << buffer << endl;
        }

        cout << "\n--- Round " << round + 1 << ": The voting result is a ";
        if(yes_voters > no_voters) cout << "YES\n\n";

        else if(yes_voters < no_voters) cout << "NO\n\n";

        else cout << "TIE\n\n";
    }

    for (int voter = 0; voter < num_voters; voter++) wait(nullptr);
    return 0;
}