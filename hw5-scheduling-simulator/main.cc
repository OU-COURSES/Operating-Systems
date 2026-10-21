#include <iostream>
#include <iomanip>
#include <fstream>
#include <algorithm>
#include <cctype>
#include <vector>
#include <queue>
using namespace std;

struct Process{
    int pid;
    int arrivalTime;
    int burstTime;

    int startTime;
    int endTime;
    int waitingTime;
};

//Used to structure the priority queue used 
struct CompareBurst {
    bool operator()(const Process& a, const Process& b) const {
        if (a.burstTime != b.burstTime)
            return a.burstTime > b.burstTime;
        if (a.arrivalTime != b.arrivalTime)
            return a.arrivalTime > b.arrivalTime;
        return a.pid > b.pid;
    }
};


void FCFS(vector<Process> processes, const int numProcesses);
void SJF(vector<Process> processes, const int numProcesses);
void RR(vector<Process> processes, int quantum);
void printList(vector<Process> list);


int main(int argc, char *argv[]){
    /****************** CHECKING COMMAND INPUT *******************/
    if(argc < 3){
        cout << "ERROR: Need to have at least 3 input arguments!\n";
        cout << "[executable_file] [input_file] [algorithm] [time quatum-if necessary]\n";
        return 1;
    }

    string algorithm = argv[2];
    transform(algorithm.begin(), algorithm.end(), algorithm.begin(), ::toupper);

    if(algorithm != "FCFS" && algorithm != "SJF" && algorithm != "RR" && algorithm != "ALL"){
        cout << "ERROR: Algorithm not include/recognized\n";
        cout << "Options include: FCFS, SJF, RR\n";
        return -1;
    }

    if((algorithm == "RR" || algorithm == "ALL") && argc != 4){
        cout << "ERROR: RR (or ALL) algorithm needs to have 4 argments\n";
        cout << "[executable_file] [input_file] [algorithm] [time quatum]\n";
        return -1;
    }

    /****************** GETTING INPUT FILE INFO *******************/
    string file_name = argv[1];
    ifstream inFile;
    inFile.open(file_name);

    if(inFile.fail()){
        cout << "ERROR: failed to open file!\n";
        return 1;
    }

    vector<Process> processes;
    priority_queue<Process, vector<Process>, CompareBurst> burstQueue;
    Process curr_process; 
    
    string input;
    size_t num_processes;
    inFile >> num_processes;
    while(!inFile.eof()){
        //getting empty line left over from num_processes and burst time
        getline(inFile, input);
        getline(inFile, input, ','); //pid
        curr_process.pid = stoi(input);

        //getting arrival
        getline(inFile, input, ',');
        curr_process.arrivalTime = stoi(input);

        //getting burst
        inFile >> input;
        curr_process.burstTime = stoi(input);

        processes.push_back(curr_process);
        burstQueue.push(curr_process);


    }



    /****************** PICK ALGORITHM *******************/

    if(processes.size() == num_processes){
        sort(processes.begin(), processes.end(),
         [](const Process& a, const Process& b) {
             if (a.arrivalTime != b.arrivalTime) return a.arrivalTime < b.arrivalTime;
             return a.pid < b.pid;
         });

        if(algorithm == "FCFS") FCFS(processes, num_processes);
        
        else if(algorithm == "SJF") SJF(processes, num_processes);
        
        else if(algorithm == "RR"){
            int quantum = stoi(argv[3]);
            RR(processes, quantum);

        } 

        else{
            FCFS(processes, num_processes);
            SJF(processes, num_processes);

            int quantum = stoi(argv[3]);
            RR(processes, quantum);
        }
    }
    
    else{
        cout << "ERROR: Process counter does NOT match accounted processes\n";
        return -1;
    } 
    cout << endl;
    return 0;
}

void printList(vector<Process> list){
    for(size_t i = 0; i < list.size(); i++){
        cout << list.at(i).pid << "\t" << list.at(i).arrivalTime << "\t" << list.at(i).burstTime << endl;
    }
}


/** FCFS SCHEDULING ALGORITHM */
void FCFS(vector<Process> processes, const int numProcesses){
    //Sorting the processes based on arrival time
    //This way it'll be first come first serve
    sort(processes.begin(), processes.end(), [](const Process &a, const Process &b){
        return a.arrivalTime < b.arrivalTime;
    });

    int currentTime = 0;
    int totalWaitingTime = 0;

    //
    for(size_t i = 0; i < processes.size(); i++){
        Process &curr_process = processes.at(i);
        
        if(currentTime < curr_process.arrivalTime) currentTime = curr_process.arrivalTime;
        
        //starting time is the current time
        curr_process.startTime = currentTime;
        
        //Waiting: the distance between the start time and the arrival time
        curr_process.waitingTime = curr_process.startTime - curr_process.arrivalTime;

        //end time: distance between the start and burst time
        curr_process.endTime = curr_process.startTime + curr_process.burstTime;

        //Moving the cpu time forward 
        currentTime = curr_process.endTime;

        totalWaitingTime += curr_process.waitingTime;
    }

    cout << "FCFS:\n";
    cout << left 
        << setw(8) << "PID"
        << setw(18) << "Arrival Time"
        << setw(18) << "Start Time"
        << setw(18) << "End Time"
        << setw(18) << "Running Time"
        << setw(18) << "Waiting Time" << endl;

    for(size_t i = 0; i < processes.size(); i++){
        Process curr_process = processes.at(i);

        cout << left
            << setw(8) << curr_process.pid
            << setw(18) << curr_process.arrivalTime
            << setw(18) << curr_process.startTime
            << setw(18) << curr_process.endTime
            << setw(18) << curr_process.burstTime
            << setw(18) << curr_process.waitingTime
            << endl;
    }

    double averageWaiting = static_cast<double>(totalWaitingTime) / numProcesses;
    cout << "\nAverage Waiting Time: " << averageWaiting << endl << endl << endl;
}


/** SJF SCHEDULING ALGORITHM */
void updateQueue(vector<Process> &processes, priority_queue<Process, vector<Process>, CompareBurst> &burstQueue,int currentTime){
    size_t i = 0;

    while (i < processes.size()) {

        if (processes[i].arrivalTime <= currentTime) {
            burstQueue.push(processes[i]);

            processes.erase(processes.begin() + i);
        }
        else {
            i++;
        }
    }
}

void SJF(vector<Process> processes, const int numProcesses){
    sort(processes.begin(), processes.end(),
     [](const Process& a, const Process& b) {
         return a.arrivalTime < b.arrivalTime;
     });
     priority_queue<Process, vector<Process>, CompareBurst> burstQueue;

    int currentTime = 0;
    int totalWaitingTime = 0;

    vector<Process> updated_processes;

    while(!processes.empty() || !burstQueue.empty()){
        //calls the function to fill the queue with processes within the currentTime
        updateQueue(processes, burstQueue, currentTime);


        if (burstQueue.empty()) {
            currentTime = processes.front().arrivalTime;
            continue;
        }

        Process curr_process = burstQueue.top();
        burstQueue.pop();

        //starting time: when the process started 
        curr_process.startTime = currentTime;

        //Waiting Time: how long the process waited to be executed
        curr_process.waitingTime = curr_process.startTime - curr_process.arrivalTime;

        //End Time: when the process finished
        curr_process.endTime = curr_process.startTime + curr_process.burstTime;

        //Updating the current time, Moving the cpu time forward 
        currentTime = curr_process.endTime;

        totalWaitingTime += curr_process.waitingTime;
        updated_processes.push_back(curr_process);
    }

    cout << "SJF:\n";
    cout << left 
    << setw(8) << "PID"
    << setw(18) << "Arrival Time"
    << setw(18) << "Start Time"
    << setw(18) << "End Time"
    << setw(18) << "Running Time"
    << setw(18) << "Waiting Time" << endl;

    for(size_t i = 0; i < updated_processes.size(); i++){
        Process curr_process = updated_processes.at(i);

        cout << left
            << setw(8) << curr_process.pid
            << setw(18) << curr_process.arrivalTime
            << setw(18) << curr_process.startTime
            << setw(18) << curr_process.endTime
            << setw(18) << curr_process.burstTime
            << setw(18) << curr_process.waitingTime
            << endl;
    }    


    double averageWaiting = static_cast<double>(totalWaitingTime) / numProcesses;
    cout << "\nAverage Waiting Time: " << averageWaiting << endl << endl;
}


/** RR SCHEDULING ALGORITHM */
void update_RR_queue(vector<Process>& processes, queue<int> &ready, int &next_unvisited, int process_size, int currentTime) {
    while((next_unvisited < process_size) && (processes[next_unvisited].arrivalTime <= currentTime)){
        ready.push(next_unvisited);

        next_unvisited++;
    }
}

//each process only gets a fixed amount of CPU time at a time, called the time quantum
void RR(vector<Process> processes, int quantum){
    if(quantum <= 0){
        cout << "Quantum must be positive\n";
        return;
    }
    int process_size = processes.size();

    // tracks how much CPU burst time processes still needs
    vector<int> remaining(process_size);

    // track of whether a process has received CPU time yet
    vector<bool> started(process_size, false);

    //Sets all the remaining time for all process as their burst time
    for(int i = 0; i < process_size; i++){
        remaining[i] = processes[i].burstTime;
    } 

    //stores processes that are ready to run
    queue<int> ready;
    //next process that has not yet been added to the ready queue
    int next = 0;
    // Number of processes that have completely finished
    int completed = 0; 

    int totalWaitingTime = 0;
    int currentTime = 0; 

    // moves every process that has arrived by currentTime into the ready queue
    update_RR_queue(processes, ready, next, process_size, currentTime);

    while(completed < process_size){
        //Pick the closest arrival time, which is the next process in the list (remember processes is sorted by arrival time in main)
        if(ready.empty()){
            currentTime = processes[next].arrivalTime; 
            update_RR_queue(processes, ready, next, process_size, currentTime);
            continue;
        }

        int top = ready.front();
        ready.pop();

        //if top choice hasn't been started, set it's start to current
        if(!started[top]){
            started[top] = true;
            processes[top].startTime = currentTime;
        }

        // Determine how long the process will run this turn.
        //picks the shortest between its remaining and quantum
        int slice = min(quantum, remaining[top]);

        currentTime += slice;
        remaining[top] -= slice;

        update_RR_queue(processes, ready, next, process_size, currentTime); // new arrivals go in BEFORE the preempted process
        if(remaining[top] > 0){
            ready.push(top);
        } 
        
        else {
            processes[top].endTime = currentTime;
            processes[top].waitingTime = processes[top].endTime
                                     - processes[top].arrivalTime
                                     - processes[top].burstTime;
            totalWaitingTime += processes[top].waitingTime;
            completed++;
        }
    }

    cout << "RR (quantum = " << quantum << "):\n";
    cout << left
         << setw(8) << "PID"
         << setw(18) << "Arrival Time"
         << setw(18) << "Start Time"
         << setw(18) << "End Time"
         << setw(18) << "Running Time"
         << setw(18) << "Waiting Time" << endl;

    for(const Process& p : processes){
        cout << left
             << setw(8) << p.pid
             << setw(18) << p.arrivalTime
             << setw(18) << p.startTime
             << setw(18) << p.endTime
             << setw(18) << p.burstTime
             << setw(18) << p.waitingTime
             << endl;
    }
    double averageWaiting = static_cast<double>(totalWaitingTime) / process_size;
    cout << "\nAverage Waiting Time: " << averageWaiting << endl << endl;
}