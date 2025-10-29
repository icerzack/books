package com.example.books.service;

import com.example.books.entity.Book;
import com.example.books.exception.ResourceNotFoundException;
import com.example.books.repository.BookRepository;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class BookServiceImpl implements BookService {

    private final BookRepository bookRepository;

    public BookServiceImpl(BookRepository bookRepository) {
        this.bookRepository = bookRepository;
    }

    @Override
    public List<Book> getAll() {
        return bookRepository.findAll();
    }

    @Override
    public Book getById(Long id) {
        return bookRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Book not found"));
    }

    @Override
    public Book create(Book book) {
        book.setId(null);
        return bookRepository.save(book);
    }

    @Override
    public Book update(Long id, Book update) {
        Book existing = bookRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Book not found"));

        existing.setTitle(update.getTitle());
        existing.setAuthor(update.getAuthor());
        existing.setYear(update.getYear());
        existing.setDescription(update.getDescription());

        return bookRepository.save(existing);
    }

    @Override
    public void delete(Long id) {
        if (!bookRepository.existsById(id)) {
            throw new ResourceNotFoundException("Book not found");
        }
        bookRepository.deleteById(id);
    }
}
